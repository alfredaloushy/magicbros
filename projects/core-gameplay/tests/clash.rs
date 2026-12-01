use glam::Vec2;
use wild_magic_core::{
    Simulation,
    clash::{CLASH_VISUAL_TIME, FireballClashes},
    model::*,
};

fn pair(gap: f32) -> Simulation {
    let mut sim = Simulation::duel();
    let owners = [sim.local_player, sim.dummy];
    for (i, (position, velocity)) in [
        (Vec2::new(-30.0, 0.0), Vec2::new(6000.0, 0.0)),
        (Vec2::new(30.0, gap), Vec2::new(-6000.0, 0.0)),
    ]
    .into_iter()
    .enumerate()
    {
        sim.world.spawn(Projectile {
            id: i as u64 + 1,
            position,
            velocity,
            owner: owners[i],
            original_caster: owners[i],
            lifetime: 2.5,
            reflected: false,
        });
    }
    sim
}

fn step(sim: &mut Simulation) {
    sim.step_players([PlayerCommand::default(); 2]);
}

#[test]
fn normal_combat_sweeps_fast_shots_into_a_clash_without_an_instant_full_blast() {
    let mut simulation = pair(0.0);
    step(&mut simulation);
    let view = simulation.snapshot();
    assert!(view.projectiles.is_empty());
    assert_eq!(view.clashes.len(), 1);
    assert!(view.clashes[0].position.length() < 0.001);
    assert_eq!(view.clashes[0].left, CLASH_VISUAL_TIME);
    assert!(
        view.effects.is_empty(),
        "clash onset must not create a normal full-damage blast"
    );
    assert_eq!(view.diagnostics.hits, 0);
    assert!(view.actors.iter().all(|a| a.actor.health == 100.0
        && a.actor.fire_hit_left == 0.0
        && a.body.impulse == Vec2::ZERO));
}

#[test]
fn near_misses_do_not_clash() {
    let mut sim = pair(20.0);
    step(&mut sim);
    assert_eq!(sim.snapshot().projectiles.len(), 2);
    assert!(sim.snapshot().clashes.is_empty());
}

#[test]
fn a_wall_hit_before_shot_contact_keeps_the_normal_impact() {
    let mut sim = pair(0.0);
    sim.world.resource_mut::<Arena>().platforms.push(Platform {
        center: Vec2::ZERO,
        half: Vec2::new(0.5, 40.0),
    });
    step(&mut sim);
    let view = sim.snapshot();
    assert!(view.clashes.is_empty());
    assert!(view.projectiles.is_empty());
    assert_eq!(view.effects.len(), 2);
    assert!(
        view.effects
            .iter()
            .all(|e| matches!(e.kind, EffectKind::Explosion))
    );
}

#[test]
fn an_earlier_player_hit_prevents_a_later_clash() {
    let mut sim = pair(0.0);
    sim.world.get_mut::<Body>(sim.dummy).unwrap().position = Vec2::ZERO;
    step(&mut sim);
    assert!(sim.snapshot().clashes.is_empty());
    assert!(!sim.snapshot().effects.is_empty());
}

#[test]
fn simultaneous_contacts_consume_each_shot_at_most_once() {
    let mut sim = pair(0.0);
    sim.world.spawn(Projectile {
        id: 3,
        position: Vec2::ZERO,
        velocity: Vec2::ZERO,
        owner: sim.local_player,
        original_caster: sim.local_player,
        lifetime: 2.5,
        reflected: false,
    });
    step(&mut sim);
    let view = sim.snapshot();
    assert_eq!(view.clashes.len(), 1);
    assert_eq!(view.projectiles.len(), 1);
}

#[test]
fn expired_shots_do_not_clash_and_old_clashes_are_removed() {
    let mut sim = pair(0.0);
    for mut shot in sim
        .world
        .query::<&mut Projectile>()
        .iter_mut(&mut sim.world)
    {
        shot.lifetime = 0.001;
    }
    step(&mut sim);
    assert!(sim.snapshot().clashes.is_empty());
    let mut sim = pair(0.0);
    step(&mut sim);
    for _ in 0..140 {
        step(&mut sim);
    }
    assert!(sim.world.resource::<FireballClashes>().clashes.is_empty());
}

fn nearby_pair() -> Simulation {
    let mut sim = pair(0.0);
    sim.world.resource_mut::<wild_magic_core::Tuning>().gravity = 0.0;
    for (entity, x) in [(sim.local_player, -80.0), (sim.dummy, 80.0)] {
        sim.world.get_mut::<Body>(entity).unwrap().position = Vec2::new(x, 0.0);
        sim.world.get_mut::<Actor>(entity).unwrap().protection = 0.0;
    }
    sim
}

#[test]
fn the_expanding_wave_hits_both_casters_once_for_half_the_tuned_damage() {
    for damage in [25.0, 40.0] {
        let mut sim = nearby_pair();
        sim.world
            .resource_mut::<wild_magic_core::Tuning>()
            .fire_damage = damage;
        step(&mut sim);
        assert!(
            sim.snapshot()
                .actors
                .iter()
                .all(|a| a.actor.health == 100.0)
        );
        for _ in 0..30 {
            step(&mut sim);
        }
        let view = sim.snapshot();
        assert!(
            view.actors
                .iter()
                .all(|a| a.actor.health == 100.0 - damage * 0.5)
        );
        assert!(
            view.actors
                .iter()
                .all(|a| a.actor.fire_hit_left > 0.0 && a.body.impulse == Vec2::ZERO)
        );
        assert_eq!(view.diagnostics.hits, 2);
        assert!(
            view.projectiles.is_empty(),
            "visual mini-fireballs must not create damaging projectiles"
        );
        for _ in 0..180 {
            step(&mut sim);
        }
        assert!(
            sim.snapshot()
                .actors
                .iter()
                .all(|a| a.actor.health == 100.0 - damage * 0.5)
        );
        assert_eq!(sim.snapshot().diagnostics.hits, 2);
    }
}

#[test]
fn wave_damage_reaches_the_final_radius_but_not_players_outside_it() {
    let mut sim = nearby_pair();
    sim.world
        .get_mut::<Body>(sim.local_player)
        .unwrap()
        .position = Vec2::new(144.0, 0.0);
    sim.world.get_mut::<Body>(sim.dummy).unwrap().position = Vec2::new(145.0, 0.0);
    step(&mut sim);
    for _ in 0..45 {
        step(&mut sim);
    }
    assert_eq!(
        sim.world.get::<Actor>(sim.local_player).unwrap().health,
        87.5
    );
    assert_eq!(sim.world.get::<Actor>(sim.dummy).unwrap().health, 100.0);
}

#[test]
fn protection_blocks_the_wave_without_delayed_damage_after_it_passes() {
    let mut sim = nearby_pair();
    sim.world
        .get_mut::<Actor>(sim.local_player)
        .unwrap()
        .protection = 0.18;
    step(&mut sim);
    for _ in 0..50 {
        step(&mut sim);
    }
    let actor = sim.world.get::<Actor>(sim.local_player).unwrap();
    assert_eq!(actor.protection, 0.0);
    assert_eq!(actor.health, 100.0);
    assert_eq!(actor.fire_hit_left, 0.0);
    assert_eq!(sim.world.get::<Actor>(sim.dummy).unwrap().health, 87.5);
}

#[test]
fn entering_residue_after_the_wave_has_passed_does_not_cause_damage() {
    let mut sim = pair(0.0);
    step(&mut sim);
    for _ in 0..60 {
        step(&mut sim);
    }
    assert!(!sim.snapshot().clashes.is_empty());
    for (entity, x) in [(sim.local_player, -80.0), (sim.dummy, 80.0)] {
        sim.world.get_mut::<Body>(entity).unwrap().position = Vec2::new(x, 0.0);
        sim.world.get_mut::<Actor>(entity).unwrap().protection = 0.0;
    }
    for _ in 0..10 {
        step(&mut sim);
    }
    assert!(
        sim.snapshot()
            .actors
            .iter()
            .all(|a| a.actor.health == 100.0)
    );
}
