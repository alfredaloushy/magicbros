use glam::Vec2;
use wild_magic_core::{Simulation, model::*};

fn launches(snapshot: &Snapshot) -> Vec<&Effect> {
    snapshot
        .effects
        .iter()
        .filter(|effect| matches!(effect.kind, EffectKind::FireballLaunch { .. }))
        .collect()
}

#[test]
fn confirmed_cast_spawns_immediately_and_launch_never_restarts_during_cooldown() {
    let mut sim = Simulation::duel();
    let command = PlayerCommand {
        cast: true,
        aim_world: Vec2::new(500.0, -233.0),
        ..Default::default()
    };
    sim.step_players([command, PlayerCommand::default()]);
    let first = sim.snapshot();
    assert_eq!(first.projectiles.len(), 1);
    let shot = &first.projectiles[0];
    assert!(
        (shot.position.x - (-220.0 + first.tuning.fire_speed * first.tuning.tick)).abs() < 0.001
    );
    assert_eq!(shot.id, 1);
    let release = launches(&first);
    assert_eq!(release.len(), 1);
    assert_eq!(release[0].left, FIREBALL_LAUNCH_VISUAL_TIME);
    assert!(
        matches!(release[0].kind, EffectKind::FireballLaunch { slot: 0, generation: 0, direction } if direction == Vec2::X)
    );
    for _ in 0..10 {
        sim.step_players([command, PlayerCommand::default()]);
    }
    let midway = sim.snapshot();
    assert_eq!(launches(&midway).len(), 1);
    assert!(launches(&midway)[0].left < FIREBALL_LAUNCH_VISUAL_TIME * 0.6);
    for _ in 0..13 {
        sim.step_players([command, PlayerCommand::default()]);
    }
    assert!(launches(&sim.snapshot()).is_empty());
    assert_eq!(sim.snapshot().diagnostics.casts, 1);
    for _ in 0..28 {
        sim.step_players([command, PlayerCommand::default()]);
    }
    assert_eq!(sim.snapshot().diagnostics.casts, 2);
    assert_eq!(launches(&sim.snapshot()).len(), 1);
}

#[test]
fn an_immediate_wall_impact_retains_the_confirmed_launch_without_bypassing_collision() {
    let mut sim = Simulation::duel();
    sim.world
        .get_mut::<Actor>(sim.local_player)
        .unwrap()
        .generation = 7;
    sim.world.resource_mut::<Arena>().platforms.push(Platform {
        center: Vec2::new(-210.0, -233.0),
        half: Vec2::new(0.25, 60.0),
    });
    sim.step_players([
        PlayerCommand {
            cast: true,
            aim_world: Vec2::new(500.0, -233.0),
            ..Default::default()
        },
        PlayerCommand::default(),
    ]);
    let snapshot = sim.snapshot();
    assert!(snapshot.projectiles.is_empty());
    assert_eq!(launches(&snapshot).len(), 1);
    assert!(matches!(
        launches(&snapshot)[0].kind,
        EffectKind::FireballLaunch { generation: 7, .. }
    ));
    let impact = snapshot
        .effects
        .iter()
        .find(|e| matches!(e.kind, EffectKind::Explosion))
        .unwrap();
    assert!(impact.position.x < -210.0);
    assert_eq!(snapshot.actors[1].actor.health, 100.0);
}
