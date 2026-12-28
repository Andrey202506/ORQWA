//! The real wind of a ride (VETER-I-SINHRONIZACIYA.md, 1) and of a route's page (its addition
//! of 25.12): Open-Meteo's forecast for the middle of the course, asked once at the start of a
//! ride and again every hour after; the head wind it gives the ride's effort; and the answers
//! a route's page keeps in memory for a quarter of an hour.

use std::time::{Duration, Instant};

use orqwa_domain::units::Meters;
use orqwa_weather::{Forecast, PAGE_AGE, Place, RIDE_AGE, Smoothed, WeatherError};

use crate::{App, AppError, Failure, JobResult, Kind, profiles};

/// How many places a route's page remembers: a rider opens a few routes in a row.
const PAGE_PLACES: usize = 8;

/// What the app knows of the wind.
#[derive(Debug)]
pub struct Wind {
    /// Whether the rider rides with the forecast's wind: the switch before the ride, on by
    /// default. Off is «без ветра», and nothing else changes.
    pub with_forecast: bool,
    /// The forecast for the place of the ride, where it was asked for, when it came.
    forecast: Option<Forecast>,
    place: Option<Place>,
    answered: Option<Instant>,
    /// The last call for the ride failed: the screen says so, and there is no wind.
    failed: bool,
    /// A request for the ride is in flight.
    asking: bool,
    /// The head wind of the last moments, eased over three seconds.
    eased: Smoothed,
    /// The answers for the pages of routes, the latest few.
    pages: Vec<PageWind>,
}

impl Default for Wind {
    fn default() -> Self {
        Self {
            with_forecast: true,
            forecast: None,
            place: None,
            answered: None,
            failed: false,
            asking: false,
            eased: Smoothed::default(),
            pages: Vec::new(),
        }
    }
}

/// What a route's page knows of the wind at one place.
#[derive(Debug, Clone)]
pub struct PageWind {
    /// The place the answer is for.
    pub place: Place,
    /// When it was asked for.
    pub asked: Instant,
    /// The answer, once it came; `None` while the request is in flight.
    pub answer: Option<Result<Forecast, WeatherError>>,
}

impl App {
    /// Whether the rider rides with the forecast's wind (the switch before the ride); on by
    /// default.
    #[must_use]
    pub fn wind_choice(&self) -> bool {
        self.wind.with_forecast
    }

    /// The rider's choice: ride with the forecast's wind, or without any.
    pub fn set_wind_choice(&mut self, on: bool) {
        self.wind.with_forecast = on;
        self.wind.eased.reset();
    }

    /// The forecast of the ride's wind, once it has come.
    #[must_use]
    pub fn wind_forecast(&self) -> Option<&Forecast> {
        self.wind.forecast.as_ref()
    }

    /// Whether the last call for the ride's wind failed: the screen then says «Прогноз не
    /// получен, едем без ветра» and the ride goes on without wind.
    #[must_use]
    pub fn wind_failed(&self) -> bool {
        self.wind.failed
    }

    /// Whether the ride's screen shows the wind rose: the rider's answer in the Interface
    /// section of the settings, on by default. It hides only the indicator; the wind still
    /// bears on the effort.
    #[must_use]
    pub fn wind_rose_shown(&self) -> bool {
        profiles::wind_rose(&self.data_dir, &self.profile.id)
    }

    /// Saves the rider's answer about the wind rose; returns it as saved.
    ///
    /// # Errors
    /// [`AppError::Reported`] if it cannot be written.
    pub fn set_wind_rose_shown(&mut self, shown: bool) -> Result<bool, AppError> {
        profiles::save_wind_rose(&self.data_dir, &self.profile.id, shown)
            .map_err(|e| AppError::Reported(Failure::new(Kind::SaveHud, e)))?;
        Ok(shown)
    }

    /// The middle of the loaded route, in degrees: the one place the wind is asked for.
    #[must_use]
    pub fn wind_place_degrees(&self) -> Option<(f64, f64)> {
        let route = self.route.as_ref()?;
        let at = route.position(Meters(route.length().0 / 2.0));
        Some((at.lat, at.lon))
    }

    /// The place of the middle of the ride's course, rounded to 0.1° — the one thing the call
    /// tells the service (VETER-I-SINHRONIZACIYA.md, 1: «больше ничего не передавать»).
    fn wind_place(&self) -> Option<Place> {
        let (lat, lon) = self.wind_place_degrees()?;
        Some(Place::new(lat, lon))
    }

    /// Asks for the ride's forecast when it is missing or older than an hour, and eases the
    /// head wind of this moment. Returns the head wind, in m/s against the rider, for the
    /// ride's step: `0` without a ride, in a group (its rides go without wind for now), with
    /// the choice off, and before a forecast came.
    pub fn wind_step(&mut self, dt: Duration) -> f64 {
        if self.ride.is_none() || self.group.is_some() || !self.wind.with_forecast {
            self.wind.eased.reset();
            return 0.0;
        }
        let Some(place) = self.wind_place() else {
            self.wind.eased.reset();
            return 0.0;
        };
        if self.wind.place != Some(place) {
            // Another course is another wind: the old answer does not speak for it.
            self.wind.forecast = None;
            self.wind.answered = None;
            self.wind.failed = false;
            self.wind.place = None;
        }
        let stale = self.wind.answered.is_none_or(|at| at.elapsed() >= RIDE_AGE);
        if stale && !self.wind.asking {
            self.wind.asking = true;
            let tx = self.jobs_tx.clone();
            self.runtime.spawn(async move {
                let result = orqwa_weather::fetch(place).await;
                let _ = tx.send(JobResult::Wind(place, result));
            });
        }
        let heading = self
            .ride
            .as_ref()
            .zip(self.route.as_ref())
            .map(|(active, route)| route.position(active.ride.state().distance).heading)
            .unwrap_or(0.0);
        let target = self.wind.forecast.as_ref().map_or(0.0, |forecast| {
            orqwa_weather::headwind_ms(forecast, heading)
        });
        self.wind.eased.step(target, dt.as_secs_f64())
    }

    /// Stores the answer for the ride's forecast. An answer for a course the rider has left is
    /// dropped: its wind is not this course's wind.
    pub fn wind_answer(&mut self, place: Place, result: Result<Forecast, WeatherError>) {
        self.wind.asking = false;
        if self.wind_place() != Some(place) {
            return;
        }
        self.wind.place = Some(place);
        self.wind.answered = Some(Instant::now());
        match result {
            Ok(forecast) => {
                self.wind.forecast = Some(forecast);
                self.wind.failed = false;
            }
            Err(_) => {
                self.wind.forecast = None;
                self.wind.failed = true;
            }
        }
    }

    /// Asks for the wind at a place for a route's page, when its answer is older than fifteen
    /// minutes or it was never asked; whether a call went out. The page does not wait for it.
    pub fn ask_wind_at(&mut self, lat_deg: f64, lon_deg: f64) -> bool {
        let place = Place::new(lat_deg, lon_deg);
        let now = Instant::now();
        self.wind
            .pages
            .retain(|page| now.duration_since(page.asked) < PAGE_AGE);
        if self.wind.pages.iter().any(|page| page.place == place) {
            // Its answer is still fresh, or a call for it is already on its way.
            return false;
        }
        if self.wind.pages.len() >= PAGE_PLACES {
            self.wind.pages.remove(0);
        }
        self.wind.pages.push(PageWind {
            place,
            asked: now,
            answer: None,
        });
        let tx = self.jobs_tx.clone();
        self.runtime.spawn(async move {
            let result = orqwa_weather::fetch(place).await;
            let _ = tx.send(JobResult::WindPage(place, result));
        });
        true
    }

    /// The wind at a place for a route's page: `None` while nothing is known yet (not asked, or
    /// the call is on its way), the forecast when it came, the failure when the call failed.
    /// Only this place's answer is returned: a route left behind never speaks for this one.
    #[must_use]
    pub fn wind_at(&self, lat_deg: f64, lon_deg: f64) -> Option<Result<Forecast, WeatherError>> {
        let place = Place::new(lat_deg, lon_deg);
        self.wind
            .pages
            .iter()
            .find(|page| page.place == place)
            .and_then(|page| page.answer.clone())
    }

    /// Stores the answer for a page's request.
    pub fn wind_page_answer(&mut self, place: Place, result: Result<Forecast, WeatherError>) {
        if let Some(page) = self.wind.pages.iter_mut().find(|page| page.place == place) {
            page.answer = Some(result);
        }
    }
}
