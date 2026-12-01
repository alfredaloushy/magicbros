//! Opt-in solo experiment. Mini-fireballs are cosmetic; the wave deals half damage.
use bevy_ecs::prelude::*;
use glam::Vec2;
use std::collections::HashSet;

use crate::{
    Tuning,
    collision::segment_box,
    model::{Actor, Arena, Body, Hit, PendingHits, Projectile, Spell},
};

pub const CLASH_VISUAL_TIME: f32 = 1.10;
pub const CLASH_FRAGMENT_COUNT: usize = 12;
pub const SHOCKWAVE_SECONDS: f32 = 0.35;
pub const SHOCKWAVE_RADIUS: f32 = 128.0;

#[derive(Clone, Debug)]
pub struct Clash {
    pub position: Vec2,
    pub left: f32,
    pub seed: u64,
    struck: Vec<Entity>,
    wave_finished: bool,
}

impl Clash {
    pub fn new(position: Vec2, seed: u64) -> Self {
        Self {
            position,
            seed,
            left: CLASH_VISUAL_TIME,
            struck: Vec::new(),
            wave_finished: false,
        }
    }
}

#[derive(Resource, Default)]
pub struct FireballClashExperiment {
    pub enabled: bool,
    pub clashes: Vec<Clash>,
}

pub fn tick(tuning: Res<Tuning>, mut experiment: ResMut<FireballClashExperiment>) {
    for clash in &mut experiment.clashes {
        clash.left -= tuning.tick;
    }
    experiment.clashes.retain(|clash| clash.left > 0.0);
}

/// Sweep relative motion against the combined radius; fast crossing shots count.
fn contact(a: &Projectile, b: &Projectile, dt: f32) -> Option<f32> {
    let offset = a.position - b.position;
    let motion = (a.velocity - b.velocity) * dt;
    let c = offset.length_squared() - 14.0_f32.powi(2);
    if c <= 0.0 {
        return Some(0.0);
    }
    let aa = motion.length_squared();
    if aa <= f32::EPSILON {
        return None;
    }
    let bb = offset.dot(motion);
    let discriminant = bb * bb - aa * c;
    if discriminant < 0.0 {
        return None;
    }
    let time = (-bb - discriminant.sqrt()) / aa;
    (0.0..=1.0).contains(&time).then_some(time)
}

pub fn collide(
    mut commands: Commands,
    tuning: Res<Tuning>,
    arena: Res<Arena>,
    shots: Query<(Entity, &Projectile)>,
    actors: Query<(Entity, &Actor, &Body)>,
    mut experiment: ResMut<FireballClashExperiment>,
) {
    if !experiment.enabled {
        return;
    }
    let mut shots: Vec<_> = shots
        .iter()
        .filter(|(_, p)| p.lifetime > tuning.tick)
        .collect();
    shots.sort_by_key(|(_, shot)| shot.id);
    // A prior wall/player hit takes precedence over a later shot/shot contact.
    let obstruction: Vec<_> = shots
        .iter()
        .map(|(_, shot)| {
            let end = shot.position + shot.velocity * tuning.tick;
            arena
                .platforms
                .iter()
                .filter_map(|p| {
                    segment_box(shot.position, end, p.center, p.half + Vec2::splat(7.0))
                })
                .chain(
                    actors
                        .iter()
                        .filter(|(e, a, _)| *e != shot.owner && a.alive())
                        .filter_map(|(_, _, body)| {
                            segment_box(
                                shot.position,
                                end,
                                body.position,
                                body.half + Vec2::splat(7.0),
                            )
                        }),
                )
                .fold(f32::INFINITY, f32::min)
        })
        .collect();
    let mut candidates = Vec::new();
    for a in 0..shots.len() {
        for b in a + 1..shots.len() {
            if let Some(time) = contact(shots[a].1, shots[b].1, tuning.tick)
                && time < obstruction[a]
                && time < obstruction[b]
            {
                candidates.push((time, a, b));
            }
        }
    }
    candidates.sort_by(|a, b| a.0.total_cmp(&b.0).then(a.1.cmp(&b.1)).then(a.2.cmp(&b.2)));
    let mut consumed = HashSet::new();
    for (time, a, b) in candidates {
        if consumed.contains(&a) || consumed.contains(&b) {
            continue;
        }
        let (entity_a, shot_a) = shots[a];
        let (entity_b, shot_b) = shots[b];
        let position = (shot_a.position
            + shot_a.velocity * tuning.tick * time
            + shot_b.position
            + shot_b.velocity * tuning.tick * time)
            * 0.5;
        experiment.clashes.push(Clash::new(
            position,
            shot_a.id.wrapping_mul(31).wrapping_add(shot_b.id),
        ));
        commands.entity(entity_a).despawn();
        commands.entity(entity_b).despawn();
        consumed.insert(a);
        consumed.insert(b);
    }
}

/// Matches the pressure-wave art's expanding radius (10 to 128 world units).
pub fn shockwave_radius(age: f32) -> f32 {
    let progress = (age / SHOCKWAVE_SECONDS).clamp(0.0, 1.0);
    10.0 + (SHOCKWAVE_RADIUS - 10.0) * (1.0 - (1.0 - progress).powi(2))
}

pub fn damage_wave(
    tuning: Res<Tuning>,
    actors: Query<(Entity, &Actor, &Body)>,
    mut hits: ResMut<PendingHits>,
    mut experiment: ResMut<FireballClashExperiment>,
) {
    if !experiment.enabled {
        return;
    }
    for clash in &mut experiment.clashes {
        if clash.wave_finished {
            continue;
        }
        let age = (CLASH_VISUAL_TIME - clash.left).max(0.0);
        let radius = shockwave_radius(age);
        for (entity, actor, body) in &actors {
            if !actor.alive() || clash.struck.contains(&entity) {
                continue;
            }
            let nearest = clash
                .position
                .clamp(body.position - body.half, body.position + body.half);
            if nearest.distance_squared(clash.position) > radius * radius {
                continue;
            }
            // No caster exemption/self-damage multiplier: everyone takes half.
            // Mark even protected contact as spent; the usual damage system blocks it.
            clash.struck.push(entity);
            hits.0.push(Hit {
                target: entity,
                damage: tuning.fire_damage * 0.5,
                spell: Some(Spell::Fireball),
                impulse: Vec2::ZERO,
                slow_duration: 0.0,
                launch: false,
            });
        }
        // Evaluate the exact maximum radius on the first tick crossing the end.
        clash.wave_finished = age >= SHOCKWAVE_SECONDS;
    }
}

/// Shared preview/presentation motion: broad radial coverage with irregular speed.
pub fn fragment(index: usize, seed: u64, age: f32) -> Option<(Vec2, Vec2, f32)> {
    let phase = (seed % 97) as f32 * 0.17;
    let variation = (index as f32 * 7.31 + phase).sin();
    let angle =
        index as f32 * std::f32::consts::TAU / CLASH_FRAGMENT_COUNT as f32 + variation * 0.12;
    let direction = Vec2::new(angle.cos(), angle.sin());
    let lifetime = 0.55 + (index as f32 * 4.17 + phase).cos() * 0.10;
    if age < 0.0 || age >= lifetime {
        return None;
    }
    let fraction = age / lifetime;
    let distance = 9.0 + age * (240.0 + variation * 45.0) * (1.0 - fraction * 0.30);
    Some((
        direction * distance,
        direction,
        0.48 * (1.0 - fraction * fraction * 0.65),
    ))
}
