//! Cycling physics for RideBack (R13–R15): how fast the virtual rider moves for a given power,
//! and which gradient the trainer should simulate.
//!
//! Forces on the rider: `P·η / v = m·g·sin θ + m·g·Crr·cos θ + ½·ρ·CdA·v_air² + m·a`.

use std::time::Duration;

use orqwa_domain::profile::{BikeType, RidingPosition, Surface};
use orqwa_domain::telemetry::SimulationParameters;
use orqwa_domain::units::{
    GradePercent, Kilograms, KilogramsPerCubicMeter, KilogramsPerMeter, Meters, MetersPerSecond,
    Percent, SquareMeters, Watts,
};

const GRAVITY: f64 = 9.81;
/// Longest integration step; larger time steps are split for stability.
const MAX_STEP: Duration = Duration::from_millis(50);
/// Below this speed the drive force is computed as if moving at it, so `P / v` stays finite
/// when starting from standstill. Kept low so any pedalling still climbs very steep ramps
/// (or terrain-model artefacts) slowly instead of stalling.
const MIN_DRIVE_SPEED: f64 = 0.1;

/// Local group assistance, applied to virtual motion and slope simulation, never measured power.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct GroupEffect {
    drag_share: f64,
    grade_offset: GradePercent,
}

impl Default for GroupEffect {
    fn default() -> Self {
        Self {
            drag_share: 1.0,
            grade_offset: GradePercent(0.0),
        }
    }
}

impl GroupEffect {
    /// Keep-together spring: 2 gradient percentage points at a 50 m gap. Relative speed
    /// can reduce the restoring force to zero, never reverse it or increase its magnitude.
    /// The caller removes its position dead zone and fades stale sources.
    #[must_use]
    pub fn band(gap: Meters, relative_speed: MetersPerSecond) -> GradePercent {
        const STIFFNESS: f64 = 2.0 / 50.0;
        if !gap.0.is_finite() || !relative_speed.0.is_finite() {
            return GradePercent(0.0);
        }
        let frequency = (GRAVITY * STIFFNESS / 100.0).sqrt();
        let damping = 2.0 * frequency * 100.0 / GRAVITY;
        let restoring = -STIFFNESS * gap.0;
        let offset =
            (restoring + damping * relative_speed.0).clamp(restoring.min(0.0), restoring.max(0.0));
        GradePercent(offset.clamp(-2.0, 2.0))
    }

    /// Limits aerodynamic shelter to 30% and the keep-together gradient to ±2 percentage points.
    /// Non-finite inputs disable assistance rather than entering the integrator or trainer.
    #[must_use]
    pub fn new(drag_share: f64, grade_offset: GradePercent) -> Self {
        if !drag_share.is_finite() || !grade_offset.0.is_finite() {
            return Self::default();
        }
        Self {
            drag_share: drag_share.clamp(0.7, 1.0),
            grade_offset: GradePercent(grade_offset.0.clamp(-2.0, 2.0)),
        }
    }

    /// The rider's setup with aerodynamic shelter, retaining mass and all other parameters.
    #[must_use]
    pub fn setup(self, setup: RiderSetup) -> RiderSetup {
        RiderSetup {
            cda: SquareMeters(setup.cda.0 * self.drag_share),
            ..setup
        }
    }

    /// The effective gradient for virtual motion, before personal trainer difficulty.
    #[must_use]
    pub fn grade(self, grade: GradePercent) -> GradePercent {
        GradePercent(grade.0 + self.grade_offset.0)
    }

    /// Share of aerodynamic drag remaining after shelter.
    #[must_use]
    pub fn drag_share(self) -> f64 {
        self.drag_share
    }

    /// Keep-together gradient offset, in percentage points.
    #[must_use]
    pub fn grade_offset(self) -> GradePercent {
        self.grade_offset
    }
}

/// Rider, bike and environment parameters (R13).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RiderSetup {
    /// Rider plus bike.
    pub mass: Kilograms,
    /// Drag area.
    pub cda: SquareMeters,
    /// Coefficient of rolling resistance.
    pub crr: f64,
    /// Share of pedal power reaching the wheel (0–1).
    pub drivetrain_efficiency: f64,
    /// Air density.
    pub air_density: KilogramsPerCubicMeter,
}

impl Default for RiderSetup {
    /// A 75 kg rider on an 8 kg road bike on the hoods, good tarmac, sea level at 15 °C.
    fn default() -> Self {
        Self {
            mass: Kilograms(83.0),
            cda: SquareMeters(0.32),
            crr: 0.004,
            drivetrain_efficiency: 0.975,
            air_density: KilogramsPerCubicMeter(1.225),
        }
    }
}

impl RiderSetup {
    /// Parameters for the trainer's slope simulation at a gradient.
    #[must_use]
    pub fn simulation_parameters(&self, grade: GradePercent) -> SimulationParameters {
        SimulationParameters {
            grade,
            wind_speed: MetersPerSecond(0.0),
            crr: self.crr,
            cw: KilogramsPerMeter(0.5 * self.air_density.0 * self.cda.0),
        }
    }
}

/// `Crr` of the surface under a road tyre. Tarmac is the baseline RideBack has always used (0.004).
/// The loose surfaces come from measured tyre data: Chung's *Rolling Resistance* field
/// measurements put a road tyre at 0.004–0.005 on smooth tarmac, 0.008–0.010 on coarse chip and
/// gravel, and 0.010–0.020 on hardpack to soft dirt; Bini, Palmer & Meredith (2014, *Proc.
/// `IMechE` Part P*) give the same order for the tyre pressures we ride at.
#[must_use]
pub fn surface_crr(surface: Surface) -> f64 {
    match surface {
        Surface::Asphalt => 0.004,
        Surface::Gravel => 0.0085,
        Surface::Dirt => 0.013,
    }
}

/// How much the bike's tyres multiply the surface's `Crr`: a road tyre is the baseline, fat
/// tyres run wide and soft. The fat figure is calibrated against a real ride: 135 W on flat
/// gravel with a 16 kg fat bike at 108 kg system mass came out at 21 km/h, which needs
/// `Crr` ≈ 0.013 — so 1.53 × the gravel surface (0.0085).
#[must_use]
pub fn bike_crr_factor(bike: BikeType) -> f64 {
    match bike {
        BikeType::Road => 1.0,
        BikeType::Gravel => 1.15,
        BikeType::Mtb => 1.45,
        BikeType::Fat => 1.53,
    }
}

/// Rolling resistance of this bike on this surface: `Crr = Crr(поверхность) × множитель велосипеда`.
#[must_use]
pub fn rolling_resistance(bike: BikeType, surface: Surface) -> f64 {
    surface_crr(surface) * bike_crr_factor(bike)
}

/// Drag area of the bike with the rider sitting upright-ish on it, before the position factor.
/// Road quotes the 0.32 m² RideBack has always used (a road rider on the hoods). The wider bars,
/// bags and tyres of the other bikes raise it; wind-tunnel reviews (Mangus & Bini 2018;
/// Blacker, Fanning & Foelcker 2017) put a hybrid/MTB rider upright at 0.45–0.55 m² and a
/// gravel rider at 0.35–0.45 m².
#[must_use]
pub fn bike_cda(bike: BikeType) -> SquareMeters {
    match bike {
        BikeType::Road => SquareMeters(0.32),
        BikeType::Gravel => SquareMeters(0.40),
        // A knobby MTB wheel and a fat wheel cost about the same frontal area; what separates
        // them is mass and rolling resistance, so the drag area is shared.
        BikeType::Mtb | BikeType::Fat => SquareMeters(0.42),
    }
}

/// How the rider's posture scales the drag area: on the drops the frontal area is smallest,
/// upright it is largest. Shares follow the wind-tunnel ordering above (drops ≈ 0.86 of hoods,
/// tops ≈ 1.12).
#[must_use]
pub fn position_cda_factor(position: RidingPosition) -> f64 {
    match position {
        RidingPosition::Low => 0.86,
        RidingPosition::Middle => 1.0,
        RidingPosition::Upright => 1.12,
    }
}

/// Drag area of this bike in this position.
#[must_use]
pub fn drag_area(bike: BikeType, position: RidingPosition) -> SquareMeters {
    SquareMeters(bike_cda(bike).0 * position_cda_factor(position))
}

/// A sensible bike mass for the type, for the rider to accept or overrule in the profile:
/// the road figure is the 8 kg RideBack has always assumed.
#[must_use]
pub fn bike_mass(bike: BikeType) -> Kilograms {
    match bike {
        BikeType::Road => Kilograms(8.0),
        BikeType::Gravel => Kilograms(10.5),
        BikeType::Mtb => Kilograms(13.0),
        BikeType::Fat => Kilograms(16.0),
    }
}

impl RiderSetup {
    /// A rider of `mass` (rider plus bike) on this bike, surface and position (R13). Efficiency
    /// and air density stay at the defaults; the rider's own mass and bike mass come from the
    /// profile, only the defaults of the preset suggest them.
    #[must_use]
    pub fn for_bike(
        bike: BikeType,
        surface: Surface,
        position: RidingPosition,
        mass: Kilograms,
    ) -> Self {
        Self {
            mass,
            cda: drag_area(bike, position),
            crr: rolling_resistance(bike, surface),
            ..Self::default()
        }
    }

    /// The same rider on the same bike, moved onto another surface — as a course overrides it
    /// for its own ride (R13). Mass, drag area, efficiency and air density stay as they were.
    #[must_use]
    pub fn on_surface(&self, bike: BikeType, surface: Surface) -> Self {
        Self {
            crr: rolling_resistance(bike, surface),
            ..*self
        }
    }
}

/// How descents are handled (R15).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum DescentMode {
    /// Gravity accelerates the rider and the trainer goes light.
    #[default]
    Coast,
    /// Descents are treated as flat: no free speed, the rider keeps pedalling.
    Flat,
}

impl DescentMode {
    /// The gradient to use for both physics and trainer under this mode.
    #[must_use]
    pub fn apply(self, grade: GradePercent) -> GradePercent {
        match self {
            Self::Coast => grade,
            Self::Flat => GradePercent(grade.0.max(0.0)),
        }
    }
}

/// The rider's scale of the trainer's effort stands between these two (22.12, п. 7): the
/// full effort is 100 %, the easiest half of it, the hardest a half again more.
pub const TRAINER_SCALE_MIN: f64 = 50.0;
/// The hardest share of the effort the rider may ask for (22.12, п. 7).
pub const TRAINER_SCALE_MAX: f64 = 150.0;
/// Above the full effort the amplification of a climb never lifts the trainer's grade past this
/// slope (22.12, п. 7): the trainer's own slope simulation keeps its room above it, and a road
/// already steeper - the Twann course has 23 % - goes to the trainer as it stands.
const TRAINER_GRADE_CAP: f64 = 20.0;

/// The gradient the trainer should simulate: the road gradient scaled by the trainer
/// difficulty (R14, 22.12, п. 7). Below the full effort everything is scaled as it has always
/// been. Above it only climbs grow, and never past the cap: a descent keeps the full effort's
/// grade, and so does a road steeper than the cap. Virtual speed always uses the unscaled road
/// gradient.
#[must_use]
pub fn trainer_grade(road: GradePercent, difficulty: Percent) -> GradePercent {
    let scale = difficulty.0.clamp(TRAINER_SCALE_MIN, TRAINER_SCALE_MAX);
    if scale > 100.0 {
        if road.0 > 0.0 && road.0 <= TRAINER_GRADE_CAP {
            return GradePercent((road.0 * scale / 100.0).min(TRAINER_GRADE_CAP));
        }
        return road;
    }
    GradePercent(road.0 * scale / 100.0)
}

/// Number of virtual gears (R9, ADR 0003).
pub const GEARS: usize = 24;
/// The easiest and hardest virtual gear, as chainring over cog: a mountain-bike low to a road
/// sprint gear. The gears between step by the same factor (about 9 %).
const LOWEST_RATIO: f64 = 0.75;
const HIGHEST_RATIO: f64 = 5.5;
/// The largest rolling resistance and wind coefficient FTMS slope simulation can carry.
const MAX_CRR: f64 = 0.0255;
const MAX_CW: f64 = 2.55;

/// Virtual gears on a single cog (R9, ADR 0003). In slope simulation the trainer brakes its
/// flywheel, turning at the speed of the real gear, as the road would at that speed. In a
/// virtual gear `r` times as long, the same cadence means `r` times the speed: the road's force
/// at that speed, times `r` for the leverage. Scaling the grade and rolling resistance by `r`
/// and the wind coefficient by `r³` makes the trainer brake exactly so.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct VirtualGears {
    real_ratio: f64,
}

impl VirtualGears {
    /// Gears for a bike with a `chainring` on a trainer with a `cog`.
    #[must_use]
    pub fn new(chainring: u8, cog: u8) -> Self {
        Self {
            real_ratio: f64::from(chainring.max(1)) / f64::from(cog.max(1)),
        }
    }

    /// The gear (index from 0) closest to the real one: where a ride starts, as it feels on the
    /// bike.
    #[must_use]
    pub fn neutral(&self) -> usize {
        (0..GEARS)
            .min_by(|&a, &b| {
                let off = |gear: usize| (self.ratio(gear) / self.real_ratio).ln().abs();
                off(a).total_cmp(&off(b))
            })
            .unwrap_or(0)
    }

    /// The ratio of `gear` (index from 0, clamped), as chainring over cog.
    #[must_use]
    pub fn ratio(&self, gear: usize) -> f64 {
        let steps = u32::try_from(GEARS - 1).map_or(1.0, f64::from);
        let index = u32::try_from(gear.min(GEARS - 1)).map_or(0.0, f64::from);
        LOWEST_RATIO * (HIGHEST_RATIO / LOWEST_RATIO).powf(index / steps)
    }

    /// The road as the trainer must simulate it in `gear`, for the rider to feel that gear. The
    /// wind goes with the rest, divided by `r`: the flywheel turns `r` times as fast as the road
    /// passes under the wheel, so the road's wind of `w` is a wind of `w / r` at the flywheel.
    /// With the coefficient scaled by `r³` the force is the same one the rider would meet on the
    /// road: `cw·r³·(v + w/r)² = cw·r·(r·v + w)²` at the flywheel's speed `r·v` (VETER-I-
    /// SINHRONIZACIYA.md, 1: «в `VirtualGears::in_gear` ветер делить на `r`»).
    #[must_use]
    pub fn in_gear(&self, road: SimulationParameters, gear: usize) -> SimulationParameters {
        let r = self.ratio(gear) / self.real_ratio;
        SimulationParameters {
            grade: GradePercent(road.grade.0 * r),
            wind_speed: MetersPerSecond(road.wind_speed.0 / r),
            crr: (road.crr * r).min(MAX_CRR),
            cw: KilogramsPerMeter((road.cw.0 * r.powi(3)).min(MAX_CW)),
        }
    }
}

/// Riders lean no further than this, however tight the bend (radians, 45°).
const MAX_LEAN: f64 = std::f64::consts::FRAC_PI_4;

/// How far a rider leans into a bend (R46): in a steady turn gravity and the centripetal force
/// balance when `tan φ = v²·κ / g`. `curvature` is 1 / radius, positive in bends to the right,
/// as is the result (radians, at most 45° either way).
#[must_use]
pub fn lean_angle(speed: MetersPerSecond, curvature: f64) -> f64 {
    (speed.0 * speed.0 * curvature / GRAVITY)
        .atan()
        .clamp(-MAX_LEAN, MAX_LEAN)
}

/// The virtual rider's motion along the road.
#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct Motion {
    speed: MetersPerSecond,
}

impl Motion {
    /// A rider already rolling at `speed`, e.g. to simulate the rest of a ride from where it is.
    #[must_use]
    pub fn moving_at(speed: MetersPerSecond) -> Self {
        Self {
            speed: MetersPerSecond(speed.0.max(0.0)),
        }
    }

    /// Current speed.
    #[must_use]
    pub fn speed(&self) -> MetersPerSecond {
        self.speed
    }

    /// Advances by `dt` with constant `power`, `grade` and head `wind`; returns the distance
    /// covered.
    pub fn step(
        &mut self,
        setup: &RiderSetup,
        power: Watts,
        grade: GradePercent,
        wind: MetersPerSecond,
        dt: Duration,
    ) -> Meters {
        let theta = (grade.0 / 100.0).atan();
        let mass = setup.mass.0;
        let gravity = mass * GRAVITY * theta.sin();
        let rolling = mass * GRAVITY * setup.crr * theta.cos();
        let drag_factor = 0.5 * setup.air_density.0 * setup.cda.0;
        let wheel_power = power.0.max(0.0) * setup.drivetrain_efficiency;

        let mut remaining = dt;
        let mut distance = 0.0;
        let mut v = self.speed.0;
        while !remaining.is_zero() {
            let step = remaining.min(MAX_STEP);
            remaining -= step;
            let h = step.as_secs_f64();

            let drive = wheel_power / v.max(MIN_DRIVE_SPEED);
            let air_speed = v + wind.0;
            let drag = drag_factor * air_speed * air_speed.abs();
            // Rolling resistance only opposes motion; it cannot push a stopped rider backwards.
            let rolling = if v > 0.0 || drive > rolling + gravity {
                rolling
            } else {
                0.0
            };
            let acceleration = (drive - gravity - rolling - drag) / mass;

            let next = (v + acceleration * h).max(0.0);
            distance += f64::midpoint(v, next) * h;
            v = next;
        }
        self.speed = MetersPerSecond(v);
        Meters(distance)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Steady speed on flat ground for `power`, integrated long enough to settle.
    fn steady_speed(setup: &RiderSetup, power: Watts) -> MetersPerSecond {
        let mut motion = Motion::moving_at(MetersPerSecond(4.0));
        for _ in 0..4000 {
            motion.step(
                setup,
                power,
                GradePercent(0.0),
                MetersPerSecond(0.0),
                Duration::from_millis(50),
            );
        }
        motion.speed()
    }

    /// Seconds to coast from `from` to `to` (m/s) with no power.
    fn seconds_to_cool(setup: &RiderSetup, from: f64, to: f64) -> f64 {
        let mut motion = Motion::moving_at(MetersPerSecond(from));
        let mut elapsed = 0.0;
        for _ in 0..4000 {
            motion.step(
                setup,
                Watts(0.0),
                GradePercent(0.0),
                MetersPerSecond(0.0),
                Duration::from_millis(50),
            );
            elapsed += 0.05;
            if motion.speed().0 <= to {
                return elapsed;
            }
        }
        elapsed
    }

    #[test]
    fn road_on_asphalt_in_the_hoods_is_the_setup_orqwa_always_used() {
        assert_eq!(
            RiderSetup::for_bike(
                BikeType::Road,
                Surface::Asphalt,
                RidingPosition::Middle,
                Kilograms(83.0)
            ),
            RiderSetup::default()
        );
        assert_eq!(rolling_resistance(BikeType::Road, Surface::Asphalt), 0.004);
        assert_eq!(
            drag_area(BikeType::Road, RidingPosition::Middle),
            SquareMeters(0.32)
        );
    }

    #[test]
    fn presets_are_ordered_from_road_to_offroad() {
        assert!(
            rolling_resistance(BikeType::Road, Surface::Asphalt)
                < rolling_resistance(BikeType::Gravel, Surface::Asphalt)
        );
        assert!(
            rolling_resistance(BikeType::Gravel, Surface::Asphalt)
                < rolling_resistance(BikeType::Mtb, Surface::Asphalt)
        );
        assert!(
            rolling_resistance(BikeType::Mtb, Surface::Asphalt)
                <= rolling_resistance(BikeType::Fat, Surface::Asphalt)
        );
        assert!(
            drag_area(BikeType::Road, RidingPosition::Middle)
                < drag_area(BikeType::Gravel, RidingPosition::Middle)
        );
        assert!(
            drag_area(BikeType::Gravel, RidingPosition::Middle)
                <= drag_area(BikeType::Mtb, RidingPosition::Middle)
        );
        assert!(
            drag_area(BikeType::Mtb, RidingPosition::Middle)
                <= drag_area(BikeType::Fat, RidingPosition::Middle)
        );
        assert!(
            drag_area(BikeType::Fat, RidingPosition::Low)
                < drag_area(BikeType::Fat, RidingPosition::Upright)
        );
        assert!(bike_mass(BikeType::Road) < bike_mass(BikeType::Fat));
        assert_eq!(bike_mass(BikeType::Fat), Kilograms(16.0));
        // The fat bike ridden upright is the calibration point of the 2022-10-04 ride: 0.47 m²,
        // inside the 0.45–0.50 m² window it was fitted with.
        let cda = drag_area(BikeType::Fat, RidingPosition::Upright).0;
        assert!((0.45..=0.50).contains(&cda), "cda {cda}");
    }

    #[test]
    fn fat_bike_on_gravel_matches_the_measured_ride() {
        // Calibrated on the 2022-10-04 ride: a 16 kg fat bike on gravel, 108 kg system mass,
        // 135 W on the flat came out at 21 km/h.
        let setup = RiderSetup::for_bike(
            BikeType::Fat,
            Surface::Gravel,
            RidingPosition::Upright,
            Kilograms(108.0),
        );
        assert!((setup.crr - 0.013).abs() < 0.0005, "crr {}", setup.crr);
        assert!((0.45..=0.50).contains(&setup.cda.0), "cda {}", setup.cda.0);
        let kmh = steady_speed(&setup, Watts(135.0)).0 * 3.6;
        println!(
            "calibration: crr {:.4} cda {:.3} → {kmh:.2} km/h at 135 W",
            setup.crr, setup.cda.0
        );
        assert!((20.0..=22.0).contains(&kmh), "steady {kmh} km/h");
    }

    #[test]
    fn coasting_on_gravel_slows_inside_the_observed_window() {
        let setup = RiderSetup::for_bike(
            BikeType::Fat,
            Surface::Gravel,
            RidingPosition::Upright,
            Kilograms(108.0),
        );
        let t = seconds_to_cool(&setup, 20.0 / 3.6, 10.0 / 3.6);
        assert!((14.0..=20.0).contains(&t), "coast {t} s");
    }

    #[test]
    fn coasting_with_the_road_setup_is_left_as_it_was() {
        let t = seconds_to_cool(&RiderSetup::default(), 20.0 / 3.6, 10.0 / 3.6);
        assert!(t >= 28.0, "road coast {t} s");
    }

    #[test]
    fn a_course_surface_override_moves_rolling_resistance_only() {
        let setup = RiderSetup::for_bike(
            BikeType::Fat,
            Surface::Asphalt,
            RidingPosition::Upright,
            Kilograms(108.0),
        );
        let gravel = setup.on_surface(BikeType::Fat, Surface::Gravel);
        assert_eq!(gravel.cda, setup.cda);
        assert_eq!(gravel.mass, setup.mass);
        assert_eq!(gravel.drivetrain_efficiency, setup.drivetrain_efficiency);
        assert!(gravel.crr > setup.crr, "crr {} → {}", setup.crr, gravel.crr);
        assert!((gravel.crr - 0.013).abs() < 0.0005, "crr {}", gravel.crr);
    }

    #[test]
    fn group_effect_is_bounded_and_neutral_is_identical_to_solo() {
        let setup = RiderSetup::default();
        assert_eq!(GroupEffect::default().setup(setup), setup);
        assert_eq!(
            GroupEffect::default().grade(GradePercent(8.0)),
            GradePercent(8.0)
        );
        for invalid in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert_eq!(
                GroupEffect::new(invalid, GradePercent(0.0)),
                GroupEffect::default()
            );
            assert_eq!(
                GroupEffect::new(0.7, GradePercent(invalid)),
                GroupEffect::default()
            );
        }
        let limited = GroupEffect::new(-100.0, GradePercent(1000.0));
        assert_eq!(limited.drag_share(), 0.7);
        assert_eq!(limited.grade_offset(), GradePercent(2.0));
        assert_eq!(limited.setup(setup).mass, setup.mass);
    }

    #[test]
    fn group_band_settles_toward_the_reference_without_reversing_the_restoring_force() {
        let setup = RiderSetup::default();
        let speed = 10.0;
        let power = Watts(
            (setup.mass.0 * GRAVITY * setup.crr
                + 0.5 * setup.air_density.0 * setup.cda.0 * speed * speed)
                * speed
                / setup.drivetrain_efficiency,
        );
        for step in [
            Duration::from_secs_f64(1.0 / 60.0),
            Duration::from_millis(200),
        ] {
            let mut motion = Motion::moving_at(MetersPerSecond(speed));
            let mut gap = 10.0;
            let mut seconds = 0.0;
            while seconds < 300.0 {
                let grade =
                    GroupEffect::band(Meters(gap), MetersPerSecond(motion.speed().0 - speed));
                assert!(
                    grade.0 * gap <= 0.0,
                    "the band only pulls toward the reference"
                );
                let covered = motion.step(&setup, power, grade, MetersPerSecond(0.0), step);
                let next = gap + speed * step.as_secs_f64() - covered.0;
                gap = next;
                seconds += step.as_secs_f64();
            }
            assert!(gap.abs() < 0.1, "band should settle: {gap}");
        }
        assert_eq!(GroupEffect::band(Meters(10.0), MetersPerSecond(2.0)).0, 0.0);
        assert_eq!(
            GroupEffect::band(Meters(f64::NAN), MetersPerSecond(0.0)),
            GradePercent(0.0)
        );
    }

    #[test]
    fn relative_speed_can_only_reduce_the_position_effect_to_zero() {
        for gap in [-1000.0, -100.0, -10.0, 0.0, 10.0, 100.0, 1000.0] {
            let stationary = GroupEffect::band(Meters(gap), MetersPerSecond(0.0)).0;
            for relative_speed in [-100.0, -10.0, -1.0, 0.0, 1.0, 10.0, 100.0] {
                let effect = GroupEffect::band(Meters(gap), MetersPerSecond(relative_speed)).0;
                assert!(
                    effect * gap <= 0.0,
                    "gap {gap}, relative speed {relative_speed}"
                );
                assert!(effect.abs() <= stationary.abs());
            }
        }
    }

    #[test]
    fn virtual_gears_step_evenly_from_low_to_high() {
        let gears = VirtualGears::new(50, 14);

        assert!((gears.ratio(0) - 0.75).abs() < 1e-9);
        assert!((gears.ratio(GEARS - 1) - 5.5).abs() < 1e-9);
        let step = gears.ratio(1) / gears.ratio(0);
        for gear in 1..GEARS {
            assert!((gears.ratio(gear) / gears.ratio(gear - 1) - step).abs() < 1e-9);
        }
        // 50/14 = 3.57: the gear nearest to it.
        let neutral = gears.neutral();
        assert!((gears.ratio(neutral) / (50.0 / 14.0)).ln().abs() < step.ln() / 2.0);
    }

    #[test]
    fn a_virtual_gear_brakes_the_flywheel_as_the_road_would_in_that_gear() {
        let gears = VirtualGears::new(50, 14);
        let road = RiderSetup::default().simulation_parameters(GradePercent(4.0));
        // What a trainer brakes in slope simulation at flywheel speed `v` (small grades).
        let mass = 83.0;
        let force = |p: SimulationParameters, v: f64| {
            mass * GRAVITY * (p.grade.0 / 100.0 + p.crr) + p.cw.0 * v * v
        };
        let v = 8.0;
        for gear in [3, gears.neutral(), 16] {
            let r = gears.ratio(gear) / (50.0 / 14.0);

            let trainer = force(gears.in_gear(road, gear), v);

            // The road's force at the gear's speed, times its leverage.
            let expected = r * force(road, r * v);
            assert!(
                (trainer - expected).abs() < 1e-6,
                "gear {gear}: {trainer} vs {expected}"
            );
        }
    }

    #[test]
    fn the_hardest_gears_stay_within_what_ftms_can_send() {
        let gears = VirtualGears::new(34, 14);
        let road = RiderSetup::default().simulation_parameters(GradePercent(8.0));

        let hardest = gears.in_gear(road, GEARS - 1);

        assert!(
            hardest.crr <= MAX_CRR && hardest.cw.0 <= MAX_CW,
            "{hardest:?}"
        );
        assert!(
            hardest.grade.0 > 8.0,
            "the grade itself is the trainer's to limit"
        );
    }

    /// Rides for two minutes at constant conditions and returns the settled speed in km/h.
    fn settled_kmh(power: f64, grade: f64) -> f64 {
        let mut motion = Motion::default();
        for _ in 0..1200 {
            motion.step(
                &RiderSetup::default(),
                Watts(power),
                GradePercent(grade),
                MetersPerSecond(0.0),
                Duration::from_millis(100),
            );
        }
        motion.speed().as_kilometers_per_hour()
    }

    #[test]
    fn flat_road_speed_matches_power_calculators() {
        // 250 W, 83 kg, CdA 0.32: about 37 km/h.
        let speed = settled_kmh(250.0, 0.0);
        assert!((36.5..37.5).contains(&speed), "{speed} km/h");
    }

    #[test]
    fn climbing_is_slow() {
        // 250 W up 8 %: about 12.6 km/h.
        let speed = settled_kmh(250.0, 8.0);
        assert!((12.0..13.2).contains(&speed), "{speed} km/h");
    }

    #[test]
    fn coasting_downhill_builds_speed() {
        // No pedalling at −6 %: terminal speed about 55 km/h.
        let speed = settled_kmh(0.0, -6.0);
        assert!((53.0..57.0).contains(&speed), "{speed} km/h");
    }

    #[test]
    fn steep_ramps_are_slow_but_never_stall() {
        // 100 W up 40 %: a crawl, but still moving.
        let speed = settled_kmh(100.0, 40.0);
        assert!((0.5..3.0).contains(&speed), "{speed} km/h");
    }

    #[test]
    fn stopped_rider_without_power_stays_put() {
        let mut motion = Motion::default();
        let distance = motion.step(
            &RiderSetup::default(),
            Watts(0.0),
            GradePercent(0.0),
            MetersPerSecond(0.0),
            Duration::from_secs(5),
        );

        assert_eq!(distance, Meters(0.0));
        assert_eq!(motion.speed(), MetersPerSecond(0.0));
    }

    #[test]
    fn head_wind_slows_the_rider() {
        let still = settled_kmh(250.0, 0.0);
        let mut motion = Motion::default();
        for _ in 0..1200 {
            motion.step(
                &RiderSetup::default(),
                Watts(250.0),
                GradePercent(0.0),
                MetersPerSecond(5.0),
                Duration::from_millis(100),
            );
        }
        assert!(motion.speed().as_kilometers_per_hour() < still - 5.0);
    }

    /// A virtual gear divides the wind by its ratio, so the force the trainer's flywheel meets
    /// is the force of the road in that gear: `cw·r³·(v + w/r)² = r·cw·(r·v + w)²` (VETER-I-
    /// SINHRONIZACIYA.md, 1: «в `VirtualGears::in_gear` ветер делить на `r`… тест обязателен»).
    #[test]
    fn a_virtual_gear_divides_the_wind_by_its_ratio() {
        let gears = VirtualGears::new(50, 11);
        let road = SimulationParameters {
            grade: GradePercent(0.0),
            wind_speed: MetersPerSecond(4.0),
            crr: 0.005,
            cw: KilogramsPerMeter(0.3),
        };
        let v = 12.0;
        for gear in [0, gears.neutral(), GEARS - 1] {
            let r = gears.ratio(gear) / gears.real_ratio;
            let in_gear = gears.in_gear(road, gear);
            assert!(
                (in_gear.wind_speed.0 - road.wind_speed.0 / r).abs() < 1e-9,
                "gear {gear}: the wind at the flywheel is w / r, got {}",
                in_gear.wind_speed.0
            );
            let flywheel = in_gear.cw.0 * (v + in_gear.wind_speed.0).powi(2);
            let on_the_road = r * road.cw.0 * (r * v + road.wind_speed.0).powi(2);
            assert!(
                (flywheel - on_the_road).abs() < 1e-9 * on_the_road.max(1.0),
                "gear {gear}: the trainer meets the road's force: {flywheel} {on_the_road}"
            );
        }
        // The wind's sign travels with it: a head wind stays one, a following one stays behind.
        let against = gears.in_gear(road, 9).wind_speed.0;
        let following = gears
            .in_gear(
                SimulationParameters {
                    wind_speed: MetersPerSecond(-4.0),
                    ..road
                },
                9,
            )
            .wind_speed
            .0;
        assert!(
            against > 0.0 && following < 0.0,
            "the wind keeps its face in a gear: {against} {following}"
        );
    }

    #[test]
    fn flat_descent_mode_removes_negative_grades() {
        assert_eq!(
            DescentMode::Flat.apply(GradePercent(-7.0)),
            GradePercent(0.0)
        );
        assert_eq!(
            DescentMode::Flat.apply(GradePercent(4.0)),
            GradePercent(4.0)
        );
        assert_eq!(
            DescentMode::Coast.apply(GradePercent(-7.0)),
            GradePercent(-7.0)
        );
    }

    #[test]
    fn difficulty_scales_trainer_grade() {
        // Below the full effort everything is scaled as it has always been (R14): the rider's
        // half of the effort halves the grade, up and down alike.
        assert_eq!(
            trainer_grade(GradePercent(6.0), Percent(50.0)),
            GradePercent(3.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(-4.0), Percent(50.0)),
            GradePercent(-2.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(6.0), Percent(100.0)),
            GradePercent(6.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(-4.0), Percent(100.0)),
            GradePercent(-4.0)
        );
        // Above the full effort only the climbs grow: 6 % becomes 9 %, 16 % is stopped by the
        // cap of +20 %, a road steeper than the cap (the Twann's 23 %) goes as it stands, and a
        // descent keeps the full effort's grade (22.12, п. 7).
        assert_eq!(
            trainer_grade(GradePercent(6.0), Percent(150.0)),
            GradePercent(9.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(16.0), Percent(150.0)),
            GradePercent(20.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(23.0), Percent(150.0)),
            GradePercent(23.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(-4.0), Percent(150.0)),
            GradePercent(-4.0)
        );
        // The scale's own edges: a figure under it asks the floor, over it the ceiling.
        assert_eq!(
            trainer_grade(GradePercent(6.0), Percent(0.0)),
            GradePercent(3.0)
        );
        assert_eq!(
            trainer_grade(GradePercent(6.0), Percent(200.0)),
            GradePercent(9.0)
        );
    }

    #[test]
    fn simulation_parameters_use_the_rider_drag() {
        let parameters = RiderSetup::default().simulation_parameters(GradePercent(3.0));

        assert!((parameters.cw.0 - 0.196).abs() < 1e-9);
        assert_eq!(parameters.grade, GradePercent(3.0));
    }

    #[test]
    fn riders_lean_into_bends_as_balance_demands() {
        // 36 km/h through a bend of 50 m radius: tan φ = 100 / (9.81 · 50), about 11.5°.
        let fast = MetersPerSecond::from_kilometers_per_hour(36.0);
        let lean = lean_angle(fast, 1.0 / 50.0).to_degrees();
        assert!((lean - 11.5).abs() < 0.1, "{lean}°");
        // To the left the other way; on the straight or standing still upright.
        assert!((lean_angle(fast, -1.0 / 50.0).to_degrees() + lean).abs() < 1e-9);
        assert!(lean_angle(fast, 0.0).abs() < 1e-12);
        assert!(lean_angle(MetersPerSecond(0.0), 1.0 / 10.0).abs() < 1e-12);
        // Twice as fast leans much further, but never past 45°.
        assert!(lean_angle(MetersPerSecond(20.0), 1.0 / 50.0) > 2.0 * lean.to_radians());
        let hairpin = lean_angle(MetersPerSecond(20.0), 1.0 / 5.0).to_degrees();
        assert!((hairpin - 45.0).abs() < 1e-9, "{hairpin}°");
    }
}
