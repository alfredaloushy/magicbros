//! Full Bevy window/renderer adapter.
//! Shared arena/HUD preview, including the Godot-authored Fireball flight atlas.
use bevy::{
    asset::RenderAssetUsages,
    prelude::*,
    render::render_resource::{Extent3d, TextureDimension, TextureFormat},
    render::view::screenshot::{Screenshot, save_to_disk},
    window::PrimaryWindow,
};
use wild_magic_core::{client::BufferedInput, model::Spell};
use wild_magic_lan::{Mode, Session};

#[allow(dead_code)]
#[path = "../../desktop/src/render.rs"]
mod render;

#[derive(Resource)]
struct Lab {
    session: Session,
    input: BufferedInput,
    cursor: glam::Vec2,
}

#[derive(Resource)]
struct PreviewImage(Handle<Image>);

#[derive(Resource)]
struct Capture {
    path: Option<String>,
    frames: u32,
}

type LabView<'w, 's> = (
    Single<'w, 's, &'static Window, With<PrimaryWindow>>,
    Single<'w, 's, (&'static Camera, &'static GlobalTransform)>,
);

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = std::env::args().skip(1).collect();
    if args.iter().any(|a| a == "--help" || a == "-h") {
        println!(
            "Wild Magic Academy\n\nSolo practice: ./run.sh --bevy\nHost: ./run.sh --bevy --host [IP:PORT]\nJoin: ./run.sh --bevy --join HOST_IP[:PORT]\nDefault TCP port: 24560\nLAN gameplay continues when unfocused; your controls are cleared."
        );
        return Ok(());
    }
    let (mode, capture) = parse_launch(args)?;
    let capture_name = match mode {
        Mode::Practice => "practice",
        Mode::Host(_) => "host",
        Mode::Join(_) => "client",
    };
    let title = match mode {
        Mode::Practice => "Core Gameplay Lab",
        Mode::Host(_) => "LAN Host / Player 1",
        Mode::Join(_) => "LAN Client / Player 2",
    };
    let session = Session::new(mode)?;
    println!("{}", session.status());
    App::new()
        .add_plugins(
            DefaultPlugins
                .set(WindowPlugin {
                    primary_window: Some(Window {
                        title: format!("Wild Magic Academy | {title}"),
                        resolution: (1280, 720).into(),
                        ..default()
                    }),
                    ..default()
                })
                .set(ImagePlugin::default_nearest()),
        )
        .insert_resource(bevy::winit::WinitSettings::continuous())
        .insert_resource(Capture {
            path: capture.then(|| format!(".cache/bevy-{capture_name}.png")),
            frames: 0,
        })
        .insert_resource(Lab {
            session,
            input: BufferedInput::default(),
            cursor: glam::Vec2::new(860.0, 593.0),
        })
        .add_systems(Startup, setup)
        .add_systems(Update, (update, capture_window).chain())
        .run();
    Ok(())
}

fn capture_window(mut capture: ResMut<Capture>, lab: Res<Lab>, mut commands: Commands) {
    capture.frames += 1;
    if capture.frames > 60
        && (lab.session.is_practice() || lab.session.connected())
        && let Some(path) = capture.path.take()
    {
        commands
            .spawn(Screenshot::primary_window())
            .observe(save_to_disk(path));
    }
}

fn parse_launch(mut args: Vec<String>) -> Result<(Mode, bool), String> {
    let capture = args.iter().any(|a| a == "--capture");
    args.retain(|a| a != "--capture");
    Ok((Mode::parse(args)?, capture))
}

fn setup(mut commands: Commands, mut images: ResMut<Assets<Image>>) {
    // Fixed virtual canvas keeps the prototype's aim and collision units consistent.
    commands.spawn((
        Camera2d,
        Projection::Orthographic(OrthographicProjection {
            scaling_mode: bevy::camera::ScalingMode::AutoMin {
                min_width: 1280.0,
                min_height: 720.0,
            },
            ..OrthographicProjection::default_2d()
        }),
    ));
    let image = Image::new_fill(
        Extent3d {
            width: 1280,
            height: 720,
            depth_or_array_layers: 1,
        },
        TextureDimension::D2,
        &[22, 21, 35, 255],
        TextureFormat::Rgba8UnormSrgb,
        RenderAssetUsages::MAIN_WORLD | RenderAssetUsages::RENDER_WORLD,
    );
    let handle = images.add(image);
    commands.spawn(Sprite::from_image(handle.clone()));
    commands.insert_resource(PreviewImage(handle));
}

fn update(
    time: Res<Time>,
    controls: (Res<ButtonInput<KeyCode>>, Res<ButtonInput<MouseButton>>),
    view: LabView,
    mut lab: ResMut<Lab>,
    preview: Res<PreviewImage>,
    mut images: ResMut<Assets<Image>>,
    mut exit: MessageWriter<AppExit>,
) {
    let (keys, mouse) = controls;
    let (window, camera) = view;
    if keys.just_pressed(KeyCode::Escape) {
        exit.write(AppExit::Success);
    }
    if !window.focused {
        lab.input = BufferedInput::default();
    } else {
        if keys.just_pressed(KeyCode::KeyR) {
            lab.session.reset_practice();
            lab.input = BufferedInput::default();
        }
        if keys.just_pressed(KeyCode::KeyT) {
            lab.session.toggle_dummy();
        }
        if keys.just_pressed(KeyCode::KeyG) {
            lab.session.toggle_dummy_spell();
        }
        if let Some(cursor) = window.cursor_position()
            && let Ok(world) = camera.0.viewport_to_world_2d(camera.1, cursor)
        {
            lab.cursor = glam::Vec2::new(world.x + 640.0, 360.0 - world.y);
        }
        let down = |a, b| (keys.pressed(a) || keys.pressed(b)) as u8 as f32;
        lab.input.command.movement = glam::Vec2::new(
            down(KeyCode::KeyD, KeyCode::ArrowRight) - down(KeyCode::KeyA, KeyCode::ArrowLeft),
            down(KeyCode::KeyW, KeyCode::ArrowUp) - down(KeyCode::KeyS, KeyCode::ArrowDown),
        );
        lab.input.command.aim_world = render::screen_to_world(lab.cursor);
        lab.input.held_cast = mouse.pressed(MouseButton::Left) || keys.pressed(KeyCode::KeyF);
        if mouse.just_pressed(MouseButton::Left) || keys.just_pressed(KeyCode::KeyF) {
            lab.input.press_cast();
        }
        lab.input.command.jump |= keys.just_pressed(KeyCode::Space);
        lab.input.command.dash |=
            keys.just_pressed(KeyCode::ShiftLeft) || keys.just_pressed(KeyCode::ShiftRight);
        lab.input.command.switch |=
            keys.just_pressed(KeyCode::KeyQ) || mouse.just_pressed(MouseButton::Right);
        if keys.just_pressed(KeyCode::Digit1) {
            lab.input.command.select = Some(Spell::Fireball);
        }
        if keys.just_pressed(KeyCode::Digit2) {
            lab.input.command.select = Some(Spell::Gust);
        }
    }
    let Lab { session, input, .. } = &mut *lab;
    session.update(time.delta_secs_f64(), window.focused, input);
    let cursor = lab.cursor;
    let session = &lab.session;
    let frame = render::draw_session(
        session.view(),
        cursor,
        window.focused || !session.is_practice(),
        "BEVY 0.18 / RENDERER ADAPTER",
        session.slot(),
        session.is_practice(),
        session.status(),
    );
    if let Some(image) = images.get_mut(&preview.0)
        && let Some(data) = image.data.as_mut()
    {
        for (pixel, color) in data.as_chunks_mut::<4>().0.iter_mut().zip(frame) {
            pixel.copy_from_slice(&[(color >> 16) as u8, (color >> 8) as u8, color as u8, 255]);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use wild_magic_core::{Simulation, model::PlayerCommand};
    use wild_magic_lan::protocol::Frame;

    #[test]
    fn normal_clash_visuals_and_damage_match_the_lan_presentation() {
        let mut simulation = Simulation::duel();
        for (entity, x) in [(simulation.local_player, -80.0), (simulation.dummy, 80.0)] {
            simulation
                .world
                .get_mut::<wild_magic_core::model::Actor>(entity)
                .unwrap()
                .protection = 0.0;
            simulation
                .world
                .get_mut::<wild_magic_core::model::Body>(entity)
                .unwrap()
                .position
                .x = x;
        }
        simulation.step_players([
            PlayerCommand {
                cast: true,
                aim_world: glam::Vec2::new(80.0, -233.0),
                ..default()
            },
            PlayerCommand {
                cast: true,
                aim_world: glam::Vec2::new(-80.0, -233.0),
                ..default()
            },
        ]);
        for _ in 0..80 {
            let snapshot = simulation.snapshot();
            if snapshot.actors.iter().all(|a| a.actor.health == 87.5) {
                assert!(!snapshot.clashes.is_empty());
                let view = Frame::from_snapshot(&snapshot, 0).view();
                let draw = |state: &wild_magic_core::model::Snapshot| {
                    render::draw_session(
                        state,
                        glam::Vec2::ZERO,
                        true,
                        "BEVY",
                        0,
                        false,
                        "CONNECTED",
                    )
                };
                assert_eq!(draw(&snapshot), draw(&view));
                return;
            }
            simulation.step_players([PlayerCommand::default(); 2]);
        }
        panic!("normal Fireballs never produced the accepted half-damage clash");
    }

    #[test]
    fn launch_uses_normal_combat_for_solo_and_lan() {
        let args = |values: &[&str]| values.iter().map(|s| s.to_string()).collect();
        assert_eq!(parse_launch(args(&[])).unwrap(), (Mode::Practice, false));
        assert_eq!(
            parse_launch(args(&["--capture"])).unwrap(),
            (Mode::Practice, true)
        );
        assert!(matches!(
            parse_launch(args(&["--host"])).unwrap().0,
            Mode::Host(_)
        ));
        assert!(matches!(
            parse_launch(args(&["--join", "127.0.0.1"])).unwrap().0,
            Mode::Join(_)
        ));
    }

    #[test]
    fn launch_age_and_pixels_match_received_state_without_replaying_old_shots() {
        use wild_magic_core::model::EffectKind;
        let mut simulation = Simulation::duel();
        simulation.step_players([
            PlayerCommand {
                cast: true,
                aim_world: glam::Vec2::new(500.0, -233.0),
                ..default()
            },
            PlayerCommand::default(),
        ]);
        let draw = |view: &wild_magic_core::model::Snapshot| {
            render::draw_session(view, glam::Vec2::ZERO, true, "BEVY", 0, false, "CONNECTED")
        };
        for age_ticks in 0..24 {
            let snapshot = simulation.snapshot();
            let received = Frame::from_snapshot(&snapshot, 0).view();
            assert_eq!(draw(&snapshot), draw(&received));
            if age_ticks == 7 {
                let release = received
                    .effects
                    .iter()
                    .find(|effect| matches!(effect.kind, EffectKind::FireballLaunch { .. }))
                    .unwrap();
                assert!(release.left < release.duration * 0.7);
                let mut restarted = received.clone();
                for effect in &mut restarted.effects {
                    if matches!(effect.kind, EffectKind::FireballLaunch { .. }) {
                        effect.left = effect.duration;
                    }
                }
                assert_ne!(draw(&received), draw(&restarted));
            }
            if age_ticks == 23 {
                assert_eq!(received.projectiles.len(), 1);
                assert!(
                    received.effects.is_empty(),
                    "joining with an older projectile must not invent a new launch"
                );
            }
            simulation.step_players([PlayerCommand::default(); 2]);
        }
    }

    #[test]
    fn fireball_presentation_matches_the_authoritative_snapshot_after_lan_conversion() {
        let mut simulation = Simulation::duel();
        simulation.step_players([
            PlayerCommand {
                aim_world: glam::Vec2::new(500.0, -100.0),
                cast: true,
                ..default()
            },
            PlayerCommand {
                aim_world: glam::Vec2::new(-500.0, -100.0),
                cast: true,
                ..default()
            },
        ]);
        for _ in 0..18 {
            simulation.step_players([PlayerCommand::default(); 2]);
        }
        let mut snapshot = simulation.snapshot();
        assert_eq!(snapshot.projectiles.len(), 2);
        for returned in [false, true] {
            snapshot.projectiles[0].reflected = returned;
            let received = Frame::from_snapshot(&snapshot, 18).view();
            let draw = |view: &wild_magic_core::model::Snapshot| {
                render::draw_session(view, glam::Vec2::ZERO, true, "BEVY", 0, false, "CONNECTED")
            };
            assert_eq!(draw(&snapshot), draw(&received));
        }
    }

    #[test]
    fn gust_wave_and_attached_wind_match_lan_state_without_changing_combat() {
        use wild_magic_core::model::{Actor, Body, EffectKind};
        for protected in [false, true] {
            let mut simulation = Simulation::duel();
            simulation
                .world
                .get_mut::<Body>(simulation.dummy)
                .unwrap()
                .position = glam::Vec2::new(-90.0, -233.0);
            simulation
                .world
                .get_mut::<Actor>(simulation.dummy)
                .unwrap()
                .protection = if protected { 1.0 } else { 0.0 };
            simulation.step_players([
                PlayerCommand {
                    cast: true,
                    select: Some(wild_magic_core::model::Spell::Gust),
                    aim_world: glam::Vec2::new(500.0, -233.0),
                    ..default()
                },
                PlayerCommand::default(),
            ]);
            let onset = simulation.snapshot();
            assert!(
                onset
                    .effects
                    .iter()
                    .any(|effect| matches!(effect.kind, EffectKind::Gust { .. }))
            );
            assert_eq!(onset.actors[1].actor.gust_launch_left > 0.0, !protected);
            assert_eq!(onset.actors[1].actor.health, 100.0);
            assert_eq!(onset.actors[1].actor.fire_hit_left, 0.0);
            for tick in 0..85 {
                let snapshot = simulation.snapshot();
                let received = Frame::from_snapshot(&snapshot, 0).view();
                let draw = |view: &wild_magic_core::model::Snapshot| {
                    render::draw_session(
                        view,
                        glam::Vec2::ZERO,
                        true,
                        "BEVY",
                        0,
                        false,
                        "CONNECTED",
                    )
                };
                assert_eq!(draw(&snapshot), draw(&received));
                if tick == 32 {
                    assert!(
                        !received.effects.is_empty(),
                        "visual wind should coast after forced motion ends"
                    );
                    assert_eq!(received.actors[1].actor.gust_launch_left, 0.0);
                }
                if tick == 84 {
                    assert!(received.effects.is_empty());
                    assert_eq!(received.actors[1].actor.health, 100.0);
                    assert_eq!(received.diagnostics.casts, 1);
                }
                simulation.step_players([PlayerCommand::default(); 2]);
            }
        }
    }

    #[test]
    fn impact_residue_and_fire_hit_feedback_match_after_lan_conversion() {
        let mut simulation = Simulation::duel();
        for entity in [simulation.local_player, simulation.dummy] {
            simulation
                .world
                .get_mut::<wild_magic_core::model::Actor>(entity)
                .unwrap()
                .protection = 0.0;
        }
        simulation.step_players([
            PlayerCommand {
                cast: true,
                aim_world: glam::Vec2::new(220.0, -233.0),
                ..default()
            },
            PlayerCommand::default(),
        ]);
        for _ in 0..100 {
            let snapshot = simulation.snapshot();
            if snapshot
                .actors
                .iter()
                .any(|view| view.actor.fire_hit_left > 0.0)
            {
                let received = Frame::from_snapshot(&snapshot, 0).view();
                assert!(
                    received
                        .actors
                        .iter()
                        .any(|view| view.actor.fire_hit_left > 0.0)
                );
                assert_eq!(
                    render::draw(&snapshot, glam::Vec2::ZERO, true),
                    render::draw(&received, glam::Vec2::ZERO, true)
                );
                for _ in 0..80 {
                    simulation.step_players([PlayerCommand::default(); 2]);
                }
                let residue = simulation.snapshot();
                assert!(!residue.effects.is_empty());
                assert!(
                    residue
                        .actors
                        .iter()
                        .all(|view| view.actor.fire_hit_left == 0.0)
                );
                let received = Frame::from_snapshot(&residue, 0).view();
                assert_eq!(
                    render::draw(&residue, glam::Vec2::ZERO, true),
                    render::draw(&received, glam::Vec2::ZERO, true)
                );
                return;
            }
            simulation.step_players([PlayerCommand::default(); 2]);
        }
        panic!("no confirmed fire hit");
    }
}
