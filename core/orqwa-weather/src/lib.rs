//! The wind a rider will meet on the road: Open-Meteo's forecast for the middle of the course,
//! and the part of that wind that blows against them (VETER-I-SINHRONIZACIYA.md, 1).
//!
//! The service is asked for the wind of the last hour of the rider's own day, at the height of
//! 10 m; the cyclist rides lower, where the wind is weaker. The words of the service and the
//! numbers of the answer are kept apart here, so the ride's screens, the trainer's command and
//! the tests all read the same answer.

use std::f64::consts::PI;
use std::time::Duration;

/// The service whose forecast the app uses; named in the about box and in `docs/CREDITS.md`
/// (its licence is CC BY 4.0).
pub const SOURCE: &str = "Open-Meteo";
/// The base of the forecast calls; no key, for non-commercial use.
pub const ENDPOINT: &str = "https://api.open-meteo.com/v1/forecast";
/// How long a call may take before the ride gives up on it (the ride's start is not delayed).
pub const TIMEOUT: Duration = Duration::from_secs(5);
/// The forecast is for the wind at 10 m; a cyclist is lower, where trees, walls and the ground
/// take the wind out of it.
pub const AT_CYCLIST_HEIGHT: f64 = 0.6;
/// Beyond this the forecast is not trusted: no more force than a strong gale of the scale.
pub const MAX_WIND_MS: f64 = 12.0;
/// Below this the air stands still for a rider, and the screen says so.
pub const CALM_MS: f64 = 0.3;
// In seconds: this toolchain's `Duration` knows no hours and minutes, so the lint's larger unit
// cannot be used here.
/// How long an answer stays the current one: a ride asks again each hour, a page of a route
/// keeps its answer for a quarter of one (VETER-I-SINHRONIZACIYA.md, 1 and 25.12).
#[allow(clippy::duration_suboptimal_units)]
pub const RIDE_AGE: Duration = Duration::from_secs(60 * 60);
/// The age of an answer a page of a route is ready to show: a quarter of the ride's hour.
#[allow(clippy::duration_suboptimal_units)]
pub const PAGE_AGE: Duration = Duration::from_secs(15 * 60);
/// The seconds over which the head wind is smoothed, so a turn does not jerk the effort.
pub const SMOOTH_SECONDS: f64 = 3.0;

/// What the service answered for the middle of the course, at the hour of the ride.
#[derive(Debug, Clone, PartialEq)]
pub struct Forecast {
    /// The wind's speed in m/s, at 10 m.
    pub speed_ms: f64,
    /// The direction it blows FROM, in degrees clockwise from north.
    pub from_deg: f64,
    /// The gusts the service gives with it, in m/s.
    pub gust_ms: f64,
    /// The hour the answer speaks of, as the service wrote it ("2026-12-26T18:00").
    pub time: String,
}

/// Why there is no forecast.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum WeatherError {
    /// The call did not come back, came back broken, or ran past [`TIMEOUT`].
    Unreachable,
    /// The answer carries no wind for that place and hour.
    NoWind,
}

impl std::fmt::Display for WeatherError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::Unreachable => write!(f, "the forecast service did not answer"),
            Self::NoWind => write!(f, "the forecast carries no wind"),
        }
    }
}

impl std::error::Error for WeatherError {}

/// The place of a course, rounded to 0.1°: enough for a wind, and it does not name the rider's
/// exact spot (VETER-I-SINHRONIZACIYA.md, 1: nothing else is sent).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct Place {
    /// Tenths of a degree of latitude, north positive.
    pub lat_tenths: i32,
    /// Tenths of a degree of longitude, east positive.
    pub lon_tenths: i32,
}

impl Place {
    /// The middle of a course, rounded to the tenth of a degree.
    #[must_use]
    pub fn new(lat_deg: f64, lon_deg: f64) -> Self {
        #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
        let lat_tenths = (lat_deg * 10.0).round() as i32;
        #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
        let lon_tenths = (lon_deg * 10.0).round() as i32;
        Self {
            lat_tenths,
            lon_tenths,
        }
    }

    /// Latitude in degrees, of the rounded place.
    #[must_use]
    pub fn lat_deg(&self) -> f64 {
        f64::from(self.lat_tenths) / 10.0
    }

    /// Longitude in degrees, of the rounded place.
    #[must_use]
    pub fn lon_deg(&self) -> f64 {
        f64::from(self.lon_tenths) / 10.0
    }
}

/// The call for a place: only the coordinates, the wind's words, and metres per second.
#[must_use]
pub fn url(place: Place) -> String {
    format!(
        "{ENDPOINT}?latitude={}&longitude={}&current=wind_speed_10m,wind_direction_10m,wind_gusts_10m&wind_speed_unit=ms",
        place.lat_deg(),
        place.lon_deg()
    )
}

/// Reads the wind out of a response. `None` values, and a body with no `current`, are
/// [`WeatherError::NoWind`]; the caller turns any error into a calm ride.
///
/// # Errors
/// [`WeatherError::NoWind`] for a body that is not JSON, or carries no wind.
pub fn parse(body: &str) -> Result<Forecast, WeatherError> {
    let value: serde_json::Value = serde_json::from_str(body).map_err(|_| WeatherError::NoWind)?;
    let current = value
        .get("current")
        .and_then(serde_json::Value::as_object)
        .ok_or(WeatherError::NoWind)?;
    let number = |key: &str| current.get(key).and_then(serde_json::Value::as_f64);
    let speed_ms = number("wind_speed_10m").ok_or(WeatherError::NoWind)?;
    let from_deg = number("wind_direction_10m").ok_or(WeatherError::NoWind)?;
    Ok(Forecast {
        speed_ms,
        from_deg: normalise(from_deg),
        gust_ms: number("wind_gusts_10m").unwrap_or(speed_ms),
        time: current
            .get("time")
            .and_then(serde_json::Value::as_str)
            .unwrap_or_default()
            .to_owned(),
    })
}

/// The wind that bears on the rider: positive against them, negative behind, in m/s at the
/// height they ride, kept within [`MAX_WIND_MS`] (the side part of the wind is left out: the
/// rider leans into it and the trainer does not feel it).
///
/// `heading` is the direction of travel in radians clockwise from north — the same `heading` the
/// route gives the screen; `from_deg` is where the wind blows FROM.
#[must_use]
pub fn headwind_ms(forecast: &Forecast, heading_rad: f64) -> f64 {
    let from_rad = forecast.from_deg.to_radians();
    let along = forecast.speed_ms * AT_CYCLIST_HEIGHT * (from_rad - heading_rad).cos();
    along.clamp(-MAX_WIND_MS, MAX_WIND_MS)
}

/// The eight points of the compass, named as the screens name them.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Compass {
    /// North.
    North,
    /// North-east.
    NorthEast,
    /// East.
    East,
    /// South-east.
    SouthEast,
    /// South.
    South,
    /// South-west.
    SouthWest,
    /// West.
    West,
    /// North-west.
    NorthWest,
}

impl Compass {
    /// Its place among the eight points, from north, clockwise.
    #[must_use]
    pub fn index(&self) -> u8 {
        match self {
            Self::North => 0,
            Self::NorthEast => 1,
            Self::East => 2,
            Self::SouthEast => 3,
            Self::South => 4,
            Self::SouthWest => 5,
            Self::West => 6,
            Self::NorthWest => 7,
        }
    }

    /// The point a direction falls in: the bounds lie at 22.5° from the cardinals, so north
    /// covers 337.5° through 22.5°.
    #[must_use]
    pub fn of(deg: f64) -> Self {
        let steps = (normalise(deg) + 22.5)
            .div_euclid(45.0)
            .floor()
            .rem_euclid(8.0);
        #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
        let step = steps as u8;
        match step {
            0 => Self::North,
            1 => Self::NorthEast,
            2 => Self::East,
            3 => Self::SouthEast,
            4 => Self::South,
            5 => Self::SouthWest,
            6 => Self::West,
            _ => Self::NorthWest,
        }
    }

    /// Its letters in the rider's language: «СЗ» in Russian, "NO" in German. A language the
    /// app has no words for keeps the short international letters.
    #[must_use]
    pub fn label(&self, lang: &str) -> &'static str {
        const RU: [&str; 8] = ["С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ"];
        const DE: [&str; 8] = ["N", "NO", "O", "SO", "S", "SW", "W", "NW"];
        const EN: [&str; 8] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
        let letters: &[&str; 8] = match lang {
            "ru" => &RU,
            "de" => &DE,
            _ => &EN,
        };
        letters[usize::from(self.index())]
    }
}

/// The head wind of the last moments, eased so a turn, or a gust, does not jump the effort:
/// an average over [`SMOOTH_SECONDS`] that starts at the first value it is given.
#[derive(Debug, Clone, Copy, Default)]
pub struct Smoothed {
    value: Option<f64>,
}

impl Smoothed {
    /// The value the ride should use now.
    #[must_use]
    pub fn value(&self) -> f64 {
        self.value.unwrap_or(0.0)
    }

    /// Moves toward `target` over `dt` seconds, taking `target` at once the first time.
    pub fn step(&mut self, target: f64, dt: f64) -> f64 {
        let eased = self.value.map_or(target, |from| {
            let part = (dt / SMOOTH_SECONDS).clamp(0.0, 1.0);
            from + (target - from) * part
        });
        self.value = Some(eased);
        eased
    }

    /// Forgets the wind: a new ride begins with the first value again.
    pub fn reset(&mut self) {
        self.value = None;
    }
}

/// Asks the service for a place. The call is given [`TIMEOUT`] and no more; the ride's start is
/// never waited for, and any failure means the ride goes without wind.
///
/// # Errors
/// [`WeatherError::Unreachable`] when the call fails, times out, or answers without a body.
pub async fn fetch(place: Place) -> Result<Forecast, WeatherError> {
    let answer = reqwest::Client::builder()
        .timeout(TIMEOUT)
        .build()
        .map_err(|_| WeatherError::Unreachable)?
        .get(url(place))
        .send()
        .await
        .map_err(|_| WeatherError::Unreachable)?
        .text()
        .await
        .map_err(|_| WeatherError::Unreachable)?;
    parse(&answer).map_err(|_| WeatherError::Unreachable)
}

/// A forecast folded into degrees, so a bearing of 360° and 0° are the same wind.
fn normalise(deg: f64) -> f64 {
    deg.rem_euclid(360.0)
}

/// Turns radians into degrees.
#[must_use]
pub fn degrees(rad: f64) -> f64 {
    rad * 180.0 / PI
}

#[cfg(test)]
mod tests {
    use std::f64::consts::{FRAC_PI_2, PI};

    use super::*;

    const SAMPLE: &str = include_str!("../samples/open-meteo.json");

    fn wind(speed_ms: f64, from_deg: f64) -> Forecast {
        Forecast {
            speed_ms,
            from_deg,
            gust_ms: speed_ms,
            time: String::new(),
        }
    }

    #[test]
    fn the_sample_answer_gives_the_wind_of_its_hour() {
        let forecast = parse(SAMPLE).expect("the saved answer carries a wind");
        assert!((forecast.speed_ms - 3.4).abs() < 1e-9, "{forecast:?}");
        assert!((forecast.from_deg - 315.0).abs() < 1e-9, "{forecast:?}");
        assert!(
            (forecast.gust_ms - 6.1).abs() < 1e-9,
            "the gusts travel with it"
        );
        assert_eq!(forecast.time, "2026-12-26T18:00", "the hour of the answer");
        assert_eq!(Compass::of(forecast.from_deg).label("ru"), "СЗ");
    }

    #[test]
    fn an_answer_without_a_wind_is_no_forecast() {
        assert_eq!(parse("{}"), Err(WeatherError::NoWind));
        assert_eq!(parse("not json"), Err(WeatherError::NoWind));
        assert_eq!(
            parse(r#"{"current":{"wind_direction_10m":10.0}}"#),
            Err(WeatherError::NoWind),
            "a direction without a speed is no wind"
        );
        assert_eq!(
            parse(r#"{"current":{"wind_speed_10m":null,"wind_direction_10m":10.0}}"#),
            Err(WeatherError::NoWind)
        );
    }

    #[test]
    fn a_head_wind_slows_and_a_tail_wind_pushes() {
        // Due north, the wind out of the north: the whole of it is against the rider.
        let against = headwind_ms(&wind(5.0, 0.0), 0.0);
        assert!(against > 0.0, "north wind riding north: {against}");
        // The same wind from behind: the same size, the other sign.
        let behind = headwind_ms(&wind(5.0, 180.0), 0.0);
        assert!(behind < 0.0, "south wind riding north: {behind}");
        assert!(
            (against + behind).abs() < 1e-9,
            "the two are equal and opposite: {against} {behind}"
        );
        // Riding east, a north wind is sideways: it bears on the effort not at all.
        let side = headwind_ms(&wind(5.0, 0.0), FRAC_PI_2);
        assert!(side.abs() < 1e-9, "a side wind is not a head wind: {side}");
    }

    #[test]
    fn the_forecast_is_read_at_the_height_of_a_cyclist_and_stays_bounded() {
        let against = headwind_ms(&wind(10.0, 0.0), 0.0);
        assert!(
            (against - 10.0 * AT_CYCLIST_HEIGHT).abs() < 1e-9,
            "the 10 m forecast at a cyclist's height: {against}"
        );
        let gale = headwind_ms(&wind(40.0, 0.0), 0.0);
        assert!(
            (gale - MAX_WIND_MS).abs() < 1e-9,
            "a forecast beyond the bound is cut to it: {gale}"
        );
        let following_gale = headwind_ms(&wind(40.0, 180.0), 0.0);
        assert!(
            (following_gale + MAX_WIND_MS).abs() < 1e-9,
            "and the same behind: {following_gale}"
        );
    }

    #[test]
    fn a_wind_across_north_is_the_same_on_both_sides_of_it() {
        // 359° and 1° are one wind a degree off north, so the head wind is continuous there.
        let west_of_north = headwind_ms(&wind(5.0, 359.0), 0.0);
        let east_of_north = headwind_ms(&wind(5.0, 1.0), 0.0);
        assert!(
            (west_of_north - east_of_north).abs() < 1e-9,
            "crossing 0° must not jump: {west_of_north} {east_of_north}"
        );
        // Riding north, a wind out of 360° is the wind out of 0°.
        let whole_turn = headwind_ms(&wind(5.0, 360.0), 0.0);
        let start = headwind_ms(&wind(5.0, 0.0), 0.0);
        assert!(
            (whole_turn - start).abs() < 1e-9,
            "360° is 0°: {whole_turn} {start}"
        );
        // The rider's heading turns past north the same way.
        let heading_west = headwind_ms(&wind(5.0, 0.0), -0.01);
        let heading_east = headwind_ms(&wind(5.0, 0.0), 2.0 * PI - 0.01);
        assert!(
            (heading_west - heading_east).abs() < 1e-9,
            "the heading crossing north is smooth: {heading_west} {heading_east}"
        );
    }

    #[test]
    fn the_eight_points_begin_at_22_5_degrees() {
        assert_eq!(Compass::of(0.0), Compass::North);
        assert_eq!(Compass::of(22.4), Compass::North);
        assert_eq!(Compass::of(22.5), Compass::NorthEast);
        assert_eq!(Compass::of(67.4), Compass::NorthEast);
        assert_eq!(Compass::of(67.5), Compass::East);
        assert_eq!(Compass::of(180.0), Compass::South);
        assert_eq!(Compass::of(270.0), Compass::West);
        assert_eq!(Compass::of(337.4), Compass::NorthWest);
        assert_eq!(Compass::of(337.5), Compass::North);
        assert_eq!(Compass::of(359.9), Compass::North);
        assert_eq!(Compass::of(-90.0), Compass::West, "a bearing below zero");
    }

    #[test]
    fn the_points_are_named_in_the_rider_s_language() {
        assert_eq!(Compass::NorthWest.label("ru"), "СЗ");
        assert_eq!(Compass::East.label("ru"), "В");
        assert_eq!(Compass::NorthWest.label("de"), "NW");
        assert_eq!(Compass::East.label("de"), "O");
        assert_eq!(Compass::NorthWest.label("en"), "NW");
        assert_eq!(
            Compass::SouthEast.label("it"),
            "SE",
            "an unknown language keeps the letters"
        );
    }

    #[test]
    fn a_place_is_the_tenth_of_a_degree_and_sends_nothing_else() {
        let place = Place::new(47.143_781, 7.24_31);
        assert_eq!((place.lat_tenths, place.lon_tenths), (471, 72));
        let call = url(place);
        assert!(call.starts_with(ENDPOINT), "{call}");
        assert!(call.contains("latitude=47.1"), "{call}");
        assert!(call.contains("longitude=7.2"), "{call}");
        assert!(call.contains("wind_speed_unit=ms"), "{call}");
        assert!(
            call.contains("current=wind_speed_10m,wind_direction_10m,wind_gusts_10m"),
            "{call}"
        );
        assert!(
            !call.contains("47.143"),
            "the exact place is not sent: {call}"
        );
        assert!(
            !call.contains("name="),
            "nothing of the rider is sent: {call}"
        );
    }

    #[test]
    fn the_head_wind_eases_over_three_seconds_and_starts_at_once() {
        let mut eased = Smoothed::default();
        assert!(
            (eased.value() - 0.0).abs() < 1e-9,
            "no wind before the first"
        );
        let first = eased.step(5.0, 1.0 / 60.0);
        assert!((first - 5.0).abs() < 1e-9, "the first value is taken whole");
        // A new wind eases over three seconds: a third of the way after one second.
        let after_one = eased.step(0.0, 1.0);
        assert!(
            (after_one - 5.0 * (1.0 - 1.0 / SMOOTH_SECONDS)).abs() < 1e-9,
            "a third of the way in one second: {after_one}"
        );
        // A turn does not jump: one frame of it moves the effort by a little.
        eased.reset();
        eased.step(5.0, 0.0);
        let in_a_frame = eased.step(-5.0, 1.0 / 60.0);
        assert!(
            in_a_frame > 4.9 && in_a_frame < 5.0,
            "a frame of a turn eases, not jumps: {in_a_frame}"
        );
    }

    #[test]
    fn radians_of_a_course_are_its_degrees() {
        assert!((degrees(PI) - 180.0).abs() < 1e-9);
        assert!((degrees(0.0) - 0.0).abs() < 1e-9);
        let against = headwind_ms(&wind(4.0, 180.0), 0.0);
        let following = headwind_ms(&wind(4.0, degrees(PI)), 0.0);
        assert!(
            (against - following).abs() < 1e-9,
            "the screen's heading is in radians from north: {against} {following}"
        );
    }

    #[test]
    fn the_call_is_given_five_seconds_at_most() {
        // The ride's start is never delayed for the wind: the call gives up inside five
        // seconds, and a failure is a calm ride (`Unreachable`).
        assert!(TIMEOUT.as_secs() <= 5, "{TIMEOUT:?}");
        assert_eq!(
            parse("").err(),
            Some(WeatherError::NoWind),
            "an empty body is no wind"
        );
    }
}
