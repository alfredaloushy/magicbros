use glam::Vec2;
use std::{
    fs::File,
    io::{self, Write},
};
use wild_magic_core::model::{EffectKind, Snapshot, Spell};
use wild_magic_core::{
    clash::{
        CLASH_FRAGMENT_COUNT, CLASH_VISUAL_TIME, Clash, SHOCKWAVE_RADIUS, SHOCKWAVE_SECONDS,
        fragment,
    },
    collision::segment_box,
};

#[path = "../../../art-animation/exports/spells/fireball-flight-v1.rs"]
mod fireball_asset;
#[path = "../../../art-animation/exports/spells/gust-burst-v1.rs"]
mod gust_asset;
#[path = "../../../art-animation/exports/spells/gust-hit-v1.rs"]
mod gust_hit_asset;
#[path = "../../../art-animation/exports/spells/fireball-hit-v1.rs"]
mod hit_asset;
#[path = "../../../art-animation/exports/spells/fireball-impact-v1.rs"]
mod impact_asset;
#[path = "../../../art-animation/exports/spells/fireball-launch-v1.rs"]
mod launch_asset;
#[path = "../../../art-animation/exports/spells/fireball-ready-v1.rs"]
mod ready_asset;
#[path = "../../../art-animation/exports/spells/fireball-clash-wave-v1.rs"]
mod wave_asset;

pub const WIDTH: usize = 1280;
pub const HEIGHT: usize = 720;
const INK: u32 = 0xe9e5fa;
const MUTED: u32 = 0x9694b4;
const FIRE: u32 = 0xffb45e;
const GUST: u32 = 0x7ee8d8;
const BLUE: u32 = 0xada1ff;

struct EffectClip {
    size: [usize; 2],
    pivot: [usize; 2],
    columns: usize,
    frames: usize,
    pixels: &'static [u8],
}

const IMPACT_CLIP: EffectClip = EffectClip {
    size: [impact_asset::WIDTH, impact_asset::HEIGHT],
    pivot: [impact_asset::PIVOT_X, impact_asset::PIVOT_Y],
    columns: impact_asset::COLUMNS,
    frames: impact_asset::FRAMES,
    pixels: impact_asset::PIXELS,
};
const HIT_CLIP: EffectClip = EffectClip {
    size: [hit_asset::WIDTH, hit_asset::HEIGHT],
    pivot: [hit_asset::PIVOT_X, hit_asset::PIVOT_Y],
    columns: hit_asset::COLUMNS,
    frames: hit_asset::FRAMES,
    pixels: hit_asset::PIXELS,
};
const WAVE_CLIP: EffectClip = EffectClip {
    size: [wave_asset::WIDTH, wave_asset::HEIGHT],
    pivot: [wave_asset::PIVOT_X, wave_asset::PIVOT_Y],
    columns: wave_asset::COLUMNS,
    frames: wave_asset::FRAMES,
    pixels: wave_asset::PIXELS,
};
const LAUNCH_CLIP: EffectClip = EffectClip {
    size: [launch_asset::WIDTH, launch_asset::HEIGHT],
    pivot: [launch_asset::PIVOT_X, launch_asset::PIVOT_Y],
    columns: launch_asset::COLUMNS,
    frames: launch_asset::FRAMES,
    pixels: launch_asset::PIXELS,
};
const READY_CLIP: EffectClip = EffectClip {
    size: [ready_asset::WIDTH, ready_asset::HEIGHT],
    pivot: [ready_asset::PIVOT_X, ready_asset::PIVOT_Y],
    columns: ready_asset::COLUMNS,
    frames: ready_asset::FRAMES,
    pixels: ready_asset::PIXELS,
};
const GUST_CLIP: EffectClip = EffectClip {
    size: [gust_asset::WIDTH, gust_asset::HEIGHT],
    pivot: [gust_asset::PIVOT_X, gust_asset::PIVOT_Y],
    columns: gust_asset::COLUMNS,
    frames: gust_asset::FRAMES,
    pixels: gust_asset::PIXELS,
};
const GUST_HIT_CLIP: EffectClip = EffectClip {
    size: [gust_hit_asset::WIDTH, gust_hit_asset::HEIGHT],
    pivot: [gust_hit_asset::PIVOT_X, gust_hit_asset::PIVOT_Y],
    columns: gust_hit_asset::COLUMNS,
    frames: gust_hit_asset::FRAMES,
    pixels: gust_hit_asset::PIXELS,
};

pub fn screen_to_world(p: Vec2) -> Vec2 {
    Vec2::new(p.x - 640.0, 360.0 - p.y)
}
fn screen(p: Vec2) -> Vec2 {
    Vec2::new(p.x + 640.0, 360.0 - p.y)
}

struct Viewport {
    scale: f32,
    width: usize,
    height: usize,
    left: usize,
    top: usize,
}

impl Viewport {
    fn new(width: usize, height: usize) -> Self {
        let scale = (width as f32 / WIDTH as f32).min(height as f32 / HEIGHT as f32);
        let draw_width = ((WIDTH as f32 * scale) as usize).min(width);
        let draw_height = ((HEIGHT as f32 * scale) as usize).min(height);
        Self {
            scale,
            width: draw_width,
            height: draw_height,
            left: (width - draw_width) / 2,
            top: (height - draw_height) / 2,
        }
    }
}

pub fn unfit(p: Vec2, width: u32, height: u32) -> Vec2 {
    let v = Viewport::new(width as usize, height as usize);
    if v.scale == 0.0 {
        return Vec2::ZERO;
    }
    (p - Vec2::new(v.left as f32, v.top as f32)) / v.scale
}

pub fn fit(frame: &[u32], buffer: &mut [u32], width: usize, height: usize) {
    let v = Viewport::new(width, height);
    buffer.fill(0x0d0c17);
    for y in 0..v.height {
        for x in 0..v.width {
            let sx = ((x as f32 / v.scale) as usize).min(WIDTH - 1);
            let sy = ((y as f32 / v.scale) as usize).min(HEIGHT - 1);
            buffer[(y + v.top) * width + x + v.left] = frame[sy * WIDTH + sx];
        }
    }
}

pub fn save_ppm(frame: &[u32], path: &str) -> io::Result<()> {
    let mut file = io::BufWriter::new(File::create(path)?);
    write!(file, "P6\n{WIDTH} {HEIGHT}\n255\n")?;
    for &c in frame {
        file.write_all(&[(c >> 16) as u8, (c >> 8) as u8, c as u8])?;
    }
    Ok(())
}

struct Canvas {
    pixels: Vec<u32>,
}
impl Canvas {
    fn new() -> Self {
        Self {
            pixels: vec![0x161523; WIDTH * HEIGHT],
        }
    }
    fn dot(&mut self, x: i32, y: i32, color: u32) {
        if x >= 0 && y >= 0 && x < WIDTH as i32 && y < HEIGHT as i32 {
            self.pixels[y as usize * WIDTH + x as usize] = color;
        }
    }
    fn rect(&mut self, x: i32, y: i32, w: i32, h: i32, color: u32) {
        for py in y.max(0)..(y + h).min(HEIGHT as i32) {
            for px in x.max(0)..(x + w).min(WIDTH as i32) {
                self.dot(px, py, color);
            }
        }
    }
    fn circle(&mut self, p: Vec2, r: f32, color: u32) {
        let radius = r.ceil() as i32;
        for y in -radius..=radius {
            for x in -radius..=radius {
                if (x * x + y * y) as f32 <= r * r {
                    self.dot(p.x as i32 + x, p.y as i32 + y, color);
                }
            }
        }
    }
    fn line(&mut self, a: Vec2, b: Vec2, width: f32, color: u32) {
        let steps = a.distance(b).ceil().max(1.0) as i32;
        for i in 0..=steps {
            self.circle(a.lerp(b, i as f32 / steps as f32), width / 2.0, color);
        }
    }
    fn ring(&mut self, center: Vec2, r: f32, width: f32, color: u32) {
        for i in 0..96 {
            let a = i as f32 * std::f32::consts::TAU / 96.0;
            let b = (i + 1) as f32 * std::f32::consts::TAU / 96.0;
            self.line(
                center + Vec2::new(a.cos(), a.sin()) * r,
                center + Vec2::new(b.cos(), b.sin()) * r,
                width,
                color,
            );
        }
    }
    fn fireball(&mut self, center: Vec2, velocity: Vec2, frame: usize, reflected: bool) {
        self.fireball_sized(center, velocity, frame, reflected, 1.0);
    }
    fn fireball_sized(
        &mut self,
        center: Vec2,
        velocity: Vec2,
        frame: usize,
        reflected: bool,
        size: f32,
    ) {
        use fireball_asset as art;
        let scale = art::WORLD_SCALE * size;
        let mut forward = Vec2::new(velocity.x, -velocity.y).normalize_or_zero();
        if forward == Vec2::ZERO {
            forward = Vec2::X;
        }
        let across = Vec2::new(-forward.y, forward.x);
        let pivot = Vec2::new(art::PIVOT_X as f32, art::PIVOT_Y as f32);
        let corners = [
            -pivot,
            Vec2::new(art::WIDTH as f32, 0.0) - pivot,
            Vec2::new(0.0, art::HEIGHT as f32) - pivot,
            Vec2::new(art::WIDTH as f32, art::HEIGHT as f32) - pivot,
        ];
        let (min, max) = corners
            .map(|p| center + (forward * p.x + across * p.y) * scale)
            .into_iter()
            .fold(
                (Vec2::splat(f32::INFINITY), Vec2::splat(f32::NEG_INFINITY)),
                |(min, max), p| (min.min(p), max.max(p)),
            );
        let frame = frame % art::FRAMES;
        let atlas_width = art::WIDTH * art::COLUMNS;
        let left = frame % art::COLUMNS * art::WIDTH;
        let top = frame / art::COLUMNS * art::HEIGHT;
        // Inverse mapping fills rotated pixels without gaps and keeps the head,
        // rather than the asymmetric sheet's center, on the collision position.
        for y in (min.y.floor() as i32).max(0)..(max.y.ceil() as i32).min(HEIGHT as i32) {
            for x in (min.x.floor() as i32).max(0)..(max.x.ceil() as i32).min(WIDTH as i32) {
                let delta = Vec2::new(x as f32 + 0.5, y as f32 + 0.5) - center;
                let source = Vec2::new(delta.dot(forward), delta.dot(across)) / scale + pivot;
                if !(0.0..art::WIDTH as f32).contains(&source.x)
                    || !(0.0..art::HEIGHT as f32).contains(&source.y)
                {
                    continue;
                }
                let index =
                    ((top + source.y as usize) * atlas_width + left + source.x as usize) * 4;
                let rgba = &art::PIXELS[index..index + 4];
                if rgba[3] != 0 {
                    self.dot(
                        x,
                        y,
                        u32::from(rgba[0]) << 16 | u32::from(rgba[1]) << 8 | u32::from(rgba[2]),
                    );
                }
            }
        }
        if reflected {
            self.ring(center, 10.0 * scale, 1.0, GUST);
        }
    }
    fn impact(&mut self, center: Vec2, radius: f32, progress: f32) {
        self.effect_clip(
            center,
            radius / impact_asset::REFERENCE_RADIUS,
            progress,
            &IMPACT_CLIP,
        );
    }
    fn clash(&mut self, clash: &Clash, state: &Snapshot) {
        let age = (CLASH_VISUAL_TIME - clash.left).max(0.0);
        let center = screen(clash.position);
        self.impact(center, state.tuning.fire_radius, age / CLASH_VISUAL_TIME);
        self.effect_clip(
            center,
            SHOCKWAVE_RADIUS / wave_asset::REFERENCE_RADIUS,
            age / SHOCKWAVE_SECONDS,
            &WAVE_CLIP,
        );
        for index in 0..CLASH_FRAGMENT_COUNT {
            let Some((offset, direction, size)) = fragment(index, clash.seed, age) else {
                continue;
            };
            let position = clash.position + offset;
            if state.platforms.iter().any(|p| {
                segment_box(
                    clash.position,
                    position,
                    p.center,
                    p.half + Vec2::splat(3.0),
                )
                .is_some()
            }) {
                continue;
            }
            let frame = (age * fireball_asset::FPS as f32) as usize + index * 2;
            self.fireball_sized(screen(position), direction, frame, false, size);
        }
    }
    fn effect_clip(&mut self, center: Vec2, scale: f32, progress: f32, art: &EffectClip) {
        self.directed_clip(center, scale, progress, art, Vec2::X);
    }
    fn directed_clip(
        &mut self,
        center: Vec2,
        scale: f32,
        progress: f32,
        art: &EffectClip,
        direction: Vec2,
    ) {
        if !scale.is_finite() || scale <= 0.0 || !progress.is_finite() {
            return;
        }
        let forward = Vec2::new(direction.x, -direction.y).normalize_or(Vec2::X);
        let across = Vec2::new(-forward.y, forward.x);
        let [width, height] = art.size;
        let pivot = Vec2::new(art.pivot[0] as f32, art.pivot[1] as f32);
        let (min, max) = [
            -pivot,
            Vec2::new(width as f32, 0.0) - pivot,
            Vec2::new(0.0, height as f32) - pivot,
            Vec2::new(width as f32, height as f32) - pivot,
        ]
        .map(|p| center + (forward * p.x + across * p.y) * scale)
        .into_iter()
        .fold(
            (Vec2::splat(f32::INFINITY), Vec2::splat(f32::NEG_INFINITY)),
            |(min, max), p| (min.min(p), max.max(p)),
        );
        // Impact is a one-shot: clamp to its transparent ending instead of looping.
        let frame = (progress.clamp(0.0, 1.0) * (art.frames - 1) as f32).round() as usize;
        let left = frame % art.columns * width;
        let top = frame / art.columns * height;
        for y in (min.y.floor() as i32).max(0)..(max.y.ceil() as i32).min(HEIGHT as i32) {
            for x in (min.x.floor() as i32).max(0)..(max.x.ceil() as i32).min(WIDTH as i32) {
                let delta = Vec2::new(x as f32 + 0.5, y as f32 + 0.5) - center;
                let source = Vec2::new(delta.dot(forward), delta.dot(across)) / scale + pivot;
                if !(0.0..width as f32).contains(&source.x)
                    || !(0.0..height as f32).contains(&source.y)
                {
                    continue;
                }
                let index =
                    ((top + source.y as usize) * width * art.columns + left + source.x as usize)
                        * 4;
                let rgba = &art.pixels[index..index + 4];
                if rgba[3] != 0 {
                    self.dot(
                        x,
                        y,
                        u32::from(rgba[0]) << 16 | u32::from(rgba[1]) << 8 | u32::from(rgba[2]),
                    );
                }
            }
        }
    }
    fn text(&mut self, x: i32, y: i32, text: &str, scale: i32, color: u32) {
        for (index, letter) in text.to_uppercase().chars().enumerate() {
            let rows = glyph(letter);
            for (row, bits) in rows.iter().enumerate() {
                for col in 0..5 {
                    if bits & (1 << (4 - col)) != 0 {
                        self.rect(
                            x + index as i32 * 6 * scale + col * scale,
                            y + row as i32 * scale,
                            scale,
                            scale,
                            color,
                        );
                    }
                }
            }
        }
    }
}

fn fireball_frame(id: u64, lifetime: f32, total_lifetime: f32) -> usize {
    let age = (total_lifetime - lifetime).max(0.0);
    let frame = (age * fireball_asset::FPS as f32).floor() as usize;
    // Stable IDs vary simultaneous shots. Remaining authoritative lifetime keeps
    // pause, host/client snapshots and Gust returns on the same animation clock.
    (frame % fireball_asset::FRAMES
        + (id.wrapping_mul(37) % fireball_asset::FRAMES as u64) as usize)
        % fireball_asset::FRAMES
}

pub fn draw(state: &Snapshot, cursor: Vec2, focused: bool) -> Vec<u32> {
    draw_with_backend(state, cursor, focused, "BEVY ECS / OFFLINE TEST WINDOW")
}

pub fn draw_with_backend(state: &Snapshot, cursor: Vec2, focused: bool, backend: &str) -> Vec<u32> {
    draw_session(state, cursor, focused, backend, 0, true, "SOLO PRACTICE")
}

#[allow(clippy::too_many_arguments)]
pub fn draw_session(
    state: &Snapshot,
    cursor: Vec2,
    focused: bool,
    backend: &str,
    local_slot: u8,
    practice: bool,
    status: &str,
) -> Vec<u32> {
    let mut c = Canvas::new();
    for y in (140..650).step_by(40) {
        c.rect(24, y, 1232, 1, 0x211f33);
    }
    for x in (40..1260).step_by(40) {
        c.rect(x, 128, 1, 530, 0x211f33);
    }
    c.text(44, 154, "01 / MOVEMENT + QUICK CASTS", 2, 0x54506c);
    c.text(44, 178, "DESKTOP TEST ARENA", 1, 0x54506c);

    // Blast art sits behind solid terrain, so ground and wall hits do not draw
    // flame over the platform face. Actors/HUD remain readable in front of it.
    for effect in &state.effects {
        if matches!(effect.kind, EffectKind::Explosion) && effect.duration > 0.0 {
            c.impact(
                screen(effect.position),
                effect.radius,
                1.0 - effect.left / effect.duration,
            );
        }
    }
    for clash in &state.clashes {
        c.clash(clash, state);
    }
    // Arena and actor geometry remains placeholder art, independent of collision.
    for p in &state.platforms {
        let top = screen(p.center + Vec2::new(-p.half.x, p.half.y));
        c.rect(
            top.x as i32,
            top.y as i32,
            (p.half.x * 2.0) as i32,
            (p.half.y * 2.0) as i32,
            0x37334e,
        );
        c.rect(
            top.x as i32,
            top.y as i32,
            (p.half.x * 2.0) as i32,
            4,
            0x8e83b2,
        );
        c.rect(
            top.x as i32 + 5,
            top.y as i32 + 8,
            (p.half.x * 2.0) as i32 - 10,
            2,
            0x49435f,
        );
    }
    for effect in &state.effects {
        let p = screen(effect.position);
        let progress = 1.0 - effect.left / effect.duration;
        match effect.kind {
            EffectKind::Explosion | EffectKind::FireballLaunch { .. } => {}
            EffectKind::Gust { direction } => {
                c.directed_clip(
                    p,
                    effect.radius / gust_asset::REFERENCE_RADIUS,
                    progress,
                    &GUST_CLIP,
                    direction,
                );
            }
        }
    }
    for projectile in &state.projectiles {
        let p = screen(projectile.position);
        c.fireball(
            p,
            projectile.velocity,
            fireball_frame(
                projectile.id,
                projectile.lifetime,
                state.tuning.fire_lifetime,
            ),
            projectile.reflected,
        );
    }
    for view in &state.actors {
        let actor = &view.actor;
        let p = screen(view.body.position);
        let color = if actor.slot == 0 { BLUE } else { 0xf0918b };
        if !actor.alive() {
            c.rect(p.x as i32 - 22, p.y as i32 + 12, 44, 12, 0x514661);
            c.text(
                p.x as i32 - 54,
                p.y as i32 - 50,
                &format!("RESPAWN {:.1}", actor.respawn_left),
                1,
                INK,
            );
            continue;
        }
        let color = if actor.hit_flash > 0.0 {
            if actor.fire_hit_left > 0.0 {
                FIRE
            } else {
                0xffffff
            }
        } else {
            color
        };
        let gust_progress = if state.tuning.gust_launch_time > 0.0 {
            1.0 - actor.gust_launch_left / state.tuning.gust_launch_time
        } else {
            1.0
        };
        let color =
            if actor.gust_launch_left > 0.0 && gust_progress < 0.45 && actor.hit_flash <= 0.0 {
                0xb2f4dd
            } else {
                color
            };
        if actor.protection > 0.0 {
            c.ring(p, 39.0, 1.0, 0x727d9c);
        }
        if actor.dash_left > 0.0 {
            let trail = Vec2::new(-actor.dash_direction.x, actor.dash_direction.y);
            c.line(p + trail * 62.0, p, 15.0, 0x4c436e);
        }
        c.rect(p.x as i32 - 16, p.y as i32 - 10, 32, 37, color);
        c.rect(p.x as i32 - 12, p.y as i32 - 27, 24, 18, 0xf0c9a8);
        // A small hat stays inside the collision silhouette.
        for row in 0..12 {
            c.rect(
                p.x as i32 - row,
                p.y as i32 - 27 + row / 2,
                row * 2 + 1,
                1,
                color,
            );
        }
        c.rect(p.x as i32 - 18, p.y as i32 - 19, 36, 4, color);
        c.rect(p.x as i32 - 16, p.y as i32 + 11, 32, 4, 0x3d304f);
        c.rect(p.x as i32 - 3, p.y as i32 + 11, 6, 4, FIRE);
        let eye_x = if actor.aim.x >= 0.0 { 5 } else { -9 };
        c.rect(p.x as i32 + eye_x, p.y as i32 - 12, 4, 4, 0x242032);
        let hand = p + Vec2::new(actor.aim.x, -actor.aim.y) * 23.0;
        c.circle(hand, 4.0, 0xf0c9a8);
        if actor.spell == Spell::Fireball {
            let frame = ((state.diagnostics.tick as f64 * state.tuning.tick as f64 * 24.0)
                as usize
                + actor.slot as usize * 17)
                % ready_asset::FRAMES;
            c.directed_clip(
                hand,
                1.0,
                frame as f32 / (ready_asset::FRAMES - 1) as f32,
                &READY_CLIP,
                Vec2::X,
            );
        }
        for effect in &state.effects {
            if let EffectKind::FireballLaunch {
                direction,
                slot,
                generation,
            } = effect.kind
                && slot == actor.slot
                && generation == actor.generation
                && effect.duration > 0.0
            {
                c.directed_clip(
                    screen(view.body.position + direction * 23.0),
                    1.0,
                    1.0 - effect.left / effect.duration,
                    &LAUNCH_CLIP,
                    direction,
                );
            }
        }
        if actor.fire_hit_left > 0.0 {
            c.effect_clip(
                p,
                1.0,
                1.0 - actor.fire_hit_left / wild_magic_core::model::FIREBALL_HIT_VISUAL_TIME,
                &HIT_CLIP,
            );
        }
        if actor.gust_launch_left > 0.0 {
            c.effect_clip(p, 1.0, gust_progress, &GUST_HIT_CLIP);
        }
        let label = if actor.slot == local_slot {
            "YOU"
        } else if practice {
            "TRAINING DUMMY"
        } else if actor.slot == 0 {
            "PLAYER 1"
        } else {
            "PLAYER 2"
        };
        c.text(
            p.x as i32 - label.len() as i32 * 3,
            p.y as i32 - 58,
            label,
            1,
            color,
        );
        if actor.gust_launch_left > 0.0 {
            c.text(p.x as i32 - 24, p.y as i32 - 72, "LAUNCHED", 1, GUST);
        } else if actor.slow_left > 0.0 {
            c.text(
                p.x as i32 - 33,
                p.y as i32 - 72,
                &format!("SLOWED {:.1}S", actor.slow_left),
                1,
                GUST,
            );
        }
        if actor.slot == local_slot || actor.health_reveal > 0.0 {
            c.rect(p.x as i32 - 25, p.y as i32 - 43, 50, 4, 0x3d354f);
            c.rect(
                p.x as i32 - 25,
                p.y as i32 - 43,
                (50.0 * (actor.health / state.tuning.health).clamp(0.0, 1.0)) as i32,
                4,
                color,
            );
        }
        if actor.slot == local_slot {
            let dir = Vec2::new(actor.aim.x, -actor.aim.y);
            for step in [42.0, 55.0, 68.0] {
                c.circle(p + dir * step, 1.0, 0xaaa1c9);
            }
        }
    }
    c.line(cursor - Vec2::X * 8.0, cursor + Vec2::X * 8.0, 1.0, INK);
    c.line(cursor - Vec2::Y * 8.0, cursor + Vec2::Y * 8.0, 1.0, INK);
    c.ring(cursor, 4.0, 1.0, INK);

    c.rect(0, 0, 1280, 116, 0x201d30);
    c.rect(0, 115, 1280, 1, 0x49405f);
    c.text(32, 20, "WILD MAGIC ACADEMY", 3, INK);
    c.text(34, 52, "CORE GAMEPLAY LAB  /  BUILD 0.1", 1, MUTED);
    let Some(local) = state
        .actors
        .iter()
        .find(|v| v.actor.slot == local_slot)
        .map(|v| &v.actor)
    else {
        c.text(34, 83, "NO LOCAL PLAYER", 2, MUTED);
        return c.pixels;
    };
    let spell_color = if local.spell == Spell::Fireball {
        FIRE
    } else {
        GUST
    };
    c.text(34, 83, &format!("HP {:05.1}", local.health), 2, BLUE);
    c.text(
        180,
        83,
        if local.spell == Spell::Fireball {
            "1 FIREBALL"
        } else {
            "2 GUST"
        },
        2,
        spell_color,
    );
    c.text(
        385,
        86,
        &format!(
            "CAST {:.1}S  DASH {:.1}S",
            local.cooldown, local.dash_cooldown
        ),
        1,
        MUTED,
    );
    c.text(850, 27, backend, 1, MUTED);
    if local.gust_launch_left > 0.0 {
        c.text(600, 86, "LAUNCHED", 1, GUST);
    } else if local.slow_left > 0.0 {
        c.text(600, 86, &format!("SLOWED {:.1}S", local.slow_left), 1, GUST);
    }
    c.text(
        385,
        101,
        if local.air_dash_available {
            "AIR DASH: READY"
        } else {
            "AIR DASH: LAND TO RECHARGE"
        },
        1,
        MUTED,
    );
    let firing = state.actors.iter().any(|a| a.dummy_firing == Some(true));
    let dummy_spell = state
        .actors
        .iter()
        .find(|a| a.dummy_firing.is_some())
        .map(|a| a.actor.spell)
        .unwrap_or_default();
    if practice {
        c.text(
            850,
            51,
            &format!(
                "DUMMY {}: {} [T]",
                if dummy_spell == Spell::Gust {
                    "GUST"
                } else {
                    "FIREBALL"
                },
                if firing { "ON" } else { "OFF" }
            ),
            2,
            if firing { FIRE } else { GUST },
        );
    } else {
        c.text(
            850,
            51,
            &status.chars().take(62).collect::<String>(),
            1,
            GUST,
        );
    }
    c.text(
        850,
        83,
        &format!(
            "HITS {}   RETURNS {}   RESPAWNS {}",
            state.diagnostics.hits, state.diagnostics.returns, state.diagnostics.respawns
        ),
        1,
        MUTED,
    );

    c.rect(0, 664, 1280, 56, 0x201d30);
    c.rect(0, 664, 1280, 1, 0x49405f);
    c.text(
        32,
        678,
        "A/D MOVE   SPACE DOUBLE JUMP   SHIFT DASH + WASD DIRECTION   MOUSE AIM   CLICK/F CAST",
        1,
        INK,
    );
    c.text(
        32,
        698,
        if practice { "1/2 SELECT SPELL   Q/RIGHT CLICK SWITCH   T DUMMY FIRE   G DUMMY SPELL   R RESET   ESC QUIT" }
        else { "1/2 SELECT SPELL   Q/RIGHT CLICK SWITCH   ESC LEAVE SESSION   HOST RESOLVES ALL COMBAT" },
        1,
        MUTED,
    );
    c.text(
        1100,
        689,
        &format!("{:.0} HZ CORE", 1.0 / state.tuning.tick),
        1,
        GUST,
    );
    if !focused {
        c.rect(420, 300, 440, 75, 0x29243b);
        c.text(448, 320, "PAUSED - FOCUS WINDOW", 3, INK);
    }
    c.pixels
}

fn glyph(c: char) -> [u8; 7] {
    match c {
        'A' => [14, 17, 17, 31, 17, 17, 17],
        'B' => [30, 17, 17, 30, 17, 17, 30],
        'C' => [14, 17, 16, 16, 16, 17, 14],
        'D' => [30, 17, 17, 17, 17, 17, 30],
        'E' => [31, 16, 16, 30, 16, 16, 31],
        'F' => [31, 16, 16, 30, 16, 16, 16],
        'G' => [14, 17, 16, 23, 17, 17, 15],
        'H' => [17, 17, 17, 31, 17, 17, 17],
        'I' => [31, 4, 4, 4, 4, 4, 31],
        'J' => [7, 2, 2, 2, 18, 18, 12],
        'K' => [17, 18, 20, 24, 20, 18, 17],
        'L' => [16, 16, 16, 16, 16, 16, 31],
        'M' => [17, 27, 21, 21, 17, 17, 17],
        'N' => [17, 25, 21, 19, 17, 17, 17],
        'O' => [14, 17, 17, 17, 17, 17, 14],
        'P' => [30, 17, 17, 30, 16, 16, 16],
        'Q' => [14, 17, 17, 17, 21, 18, 13],
        'R' => [30, 17, 17, 30, 20, 18, 17],
        'S' => [15, 16, 16, 14, 1, 1, 30],
        'T' => [31, 4, 4, 4, 4, 4, 4],
        'U' => [17, 17, 17, 17, 17, 17, 14],
        'V' => [17, 17, 17, 17, 17, 10, 4],
        'W' => [17, 17, 17, 21, 21, 21, 10],
        'X' => [17, 17, 10, 4, 10, 17, 17],
        'Y' => [17, 17, 10, 4, 4, 4, 4],
        'Z' => [31, 1, 2, 4, 8, 16, 31],
        '0' => [14, 17, 19, 21, 25, 17, 14],
        '1' => [4, 12, 4, 4, 4, 4, 14],
        '2' => [14, 17, 1, 2, 4, 8, 31],
        '3' => [30, 1, 1, 14, 1, 1, 30],
        '4' => [2, 6, 10, 18, 31, 2, 2],
        '5' => [31, 16, 16, 30, 1, 1, 30],
        '6' => [14, 16, 16, 30, 17, 17, 14],
        '7' => [31, 1, 2, 4, 8, 8, 8],
        '8' => [14, 17, 17, 14, 17, 17, 14],
        '9' => [14, 17, 17, 15, 1, 1, 14],
        '/' => [1, 2, 2, 4, 8, 8, 16],
        '-' => [0, 0, 0, 31, 0, 0, 0],
        '+' => [0, 4, 4, 31, 4, 4, 0],
        '.' => [0, 0, 0, 0, 0, 12, 12],
        ':' => [0, 12, 12, 0, 12, 12, 0],
        '[' => [14, 8, 8, 8, 8, 8, 14],
        ']' => [14, 2, 2, 2, 2, 2, 14],
        _ => [0; 7],
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use wild_magic_core::{Simulation, Tuning, model::Actor};

    #[test]
    fn rendered_pixels_and_aim_use_the_same_letterbox_transform() {
        let frame: Vec<_> = (0..WIDTH * HEIGHT).map(|i| i as u32).collect();
        for (width, height) in [(1001, 800), (1600, 601), (801, 451)] {
            let mut buffer = vec![0; width * height];
            fit(&frame, &mut buffer, width, height);
            let v = Viewport::new(width, height);
            for (x, y) in [
                (v.left, v.top),
                (width / 2, height / 2),
                (v.left + v.width - 1, v.top + v.height - 1),
            ] {
                let p = unfit(Vec2::new(x as f32, y as f32), width as u32, height as u32);
                let expected = frame[p.y as usize * WIDTH + p.x as usize];
                assert_eq!(buffer[y * width + x], expected);
            }
        }
        assert_eq!(unfit(Vec2::ZERO, 0, 0), Vec2::ZERO);
    }

    #[test]
    fn health_bars_follow_tuning_instead_of_assuming_one_hundred_hp() {
        let mut sim = Simulation::new(Tuning {
            health: 200.0,
            ..Default::default()
        });
        sim.world.get_mut::<Actor>(sim.local_player).unwrap().health = 100.0;
        let frame = draw(&sim.snapshot(), Vec2::ZERO, true);
        assert_eq!(frame[550 * WIDTH + 419], BLUE);
        assert_eq!(frame[550 * WIDTH + 420], 0x3d354f);
    }

    #[test]
    fn rendering_tolerates_a_missing_local_actor() {
        let mut snapshot = Simulation::default().snapshot();
        snapshot.actors.retain(|actor| actor.actor.slot != 0);
        assert_eq!(draw(&snapshot, Vec2::ZERO, true).len(), WIDTH * HEIGHT);
    }

    #[test]
    fn clash_preview_draws_then_finishes_without_stale_fireballs_or_wave() {
        let mut snapshot = Simulation::default().snapshot();
        let baseline = draw(&snapshot, Vec2::ZERO, true);
        let mut clash = Clash::new(Vec2::ZERO, 33);
        clash.left -= 0.14;
        snapshot.clashes.push(clash);
        let burst = draw(&snapshot, Vec2::ZERO, true);
        assert_ne!(baseline, burst);
        snapshot.clashes[0].left = CLASH_VISUAL_TIME - 0.40;
        let fragments = draw(&snapshot, Vec2::ZERO, true);
        assert_ne!(burst, fragments);
        assert_ne!(baseline, fragments);
        snapshot.clashes[0].left = 0.0;
        assert_eq!(baseline, draw(&snapshot, Vec2::ZERO, true));
        assert!(snapshot.actors.iter().all(|a| a.actor.fire_hit_left == 0.0));
    }

    #[test]
    fn gust_pressure_wave_tracks_aim_range_and_finishes_without_looping() {
        let center = Vec2::new(640.0, 360.0);
        for direction in [Vec2::X, -Vec2::X, Vec2::Y, -Vec2::Y, Vec2::ONE.normalize()] {
            let mut canvas = Canvas::new();
            canvas.directed_clip(
                center,
                190.0 / gust_asset::REFERENCE_RADIUS,
                0.35,
                &GUST_CLIP,
                direction,
            );
            let forward = Vec2::new(direction.x, -direction.y);
            let across = Vec2::new(-forward.y, forward.x);
            let points: Vec<_> = canvas
                .pixels
                .iter()
                .enumerate()
                .filter(|(_, pixel)| **pixel != 0x161523)
                .map(|(i, _)| {
                    Vec2::new((i % WIDTH) as f32 + 0.5, (i / WIDTH) as f32 + 0.5) - center
                })
                .collect();
            assert!(points.len() > 250);
            assert!(
                points.iter().all(|point| point.length() < 194.0
                    && point.dot(forward) >= point.length() * 0.35 - 4.0)
            );
            assert!(points.iter().any(|point| point.dot(across) > 65.0));
            assert!(points.iter().any(|point| point.dot(across) < -65.0));
            for progress in [1.0, 1.5] {
                canvas.pixels.fill(0x161523);
                canvas.directed_clip(
                    center,
                    190.0 / gust_asset::REFERENCE_RADIUS,
                    progress,
                    &GUST_CLIP,
                    direction,
                );
                assert!(canvas.pixels.iter().all(|&pixel| pixel == 0x161523));
            }
        }
    }

    #[test]
    fn gust_hit_wind_follows_the_launched_body_and_clears_with_its_timer() {
        let mut snapshot = Simulation::default().snapshot();
        snapshot.actors[0].actor.hit_flash = 0.0;
        for position in [Vec2::new(-220.0, -233.0), Vec2::new(90.0, -100.0)] {
            snapshot.actors[0].body.position = position;
            // Past the tint: only the body-local wind artwork should differ.
            snapshot.actors[0].actor.gust_launch_left = 0.08;
            let wind = draw(&snapshot, Vec2::ZERO, true);
            snapshot.actors[0].actor.gust_launch_left = 0.0;
            let plain = draw(&snapshot, Vec2::ZERO, true);
            let center = screen(position);
            let changed: Vec<_> = wind
                .iter()
                .zip(&plain)
                .enumerate()
                .filter(|(_, (a, b))| a != b)
                .map(|(i, _)| Vec2::new((i % WIDTH) as f32, (i / WIDTH) as f32) - center)
                // The existing LAUNCHED status label is separate from the clip.
                .filter(|point| point.y > -40.0)
                .collect();
            assert!(!changed.is_empty());
            assert!(
                changed
                    .iter()
                    .all(|point| point.x.abs() < 36.0 && point.y < 40.0)
            );
        }
        let mut canvas = Canvas::new();
        canvas.effect_clip(Vec2::new(640.0, 360.0), 1.0, 1.0, &GUST_HIT_CLIP);
        assert!(canvas.pixels.iter().all(|&pixel| pixel == 0x161523));
        snapshot.tuning.gust_launch_time = 0.0;
        assert_eq!(draw(&snapshot, Vec2::ZERO, true).len(), WIDTH * HEIGHT);
    }

    #[test]
    fn ready_motes_follow_aim_animate_and_require_a_living_fireball_caster() {
        let mut snapshot = Simulation::default().snapshot();
        for (position, aim) in [
            (Vec2::new(-220.0, -233.0), Vec2::X),
            (Vec2::new(90.0, -100.0), Vec2::ONE.normalize()),
        ] {
            snapshot.actors[0].body.position = position;
            snapshot.actors[0].actor.aim = aim;
            let hand = screen(position + aim * 23.0);
            let patch = |pixels: Vec<u32>| -> Vec<u32> {
                let mut crop = Vec::new();
                for y in hand.y as usize - 27..hand.y as usize + 27 {
                    crop.extend_from_slice(
                        &pixels[y * WIDTH + hand.x as usize - 27..y * WIDTH + hand.x as usize + 27],
                    );
                }
                crop
            };
            let ready = patch(draw(&snapshot, Vec2::ZERO, true));
            snapshot.diagnostics.tick += 30;
            assert_ne!(ready, patch(draw(&snapshot, Vec2::ZERO, true)));
            snapshot.actors[0].actor.spell = Spell::Gust;
            assert_ne!(ready, patch(draw(&snapshot, Vec2::ZERO, true)));
            snapshot.actors[0].actor.health = 0.0;
            let defeated = patch(draw(&snapshot, Vec2::ZERO, true));
            snapshot.actors[0].actor.spell = Spell::Fireball;
            assert_eq!(defeated, patch(draw(&snapshot, Vec2::ZERO, true)));
            snapshot.actors[0].actor.health = 100.0;
        }
    }

    #[test]
    fn launch_rotates_around_a_bright_hand_pivot_and_finishes_transparently() {
        let center = Vec2::new(640.0, 360.0);
        for direction in [Vec2::X, -Vec2::X, Vec2::Y, -Vec2::Y, Vec2::ONE] {
            let mut canvas = Canvas::new();
            canvas.directed_clip(center, 1.0, 0.0, &LAUNCH_CLIP, direction);
            assert!(canvas.pixels[360 * WIDTH + 640] >> 16 > 240);
            let onset = canvas.pixels.clone();
            canvas.pixels.fill(0x161523);
            canvas.directed_clip(center, 1.0, 0.4, &LAUNCH_CLIP, direction);
            assert_ne!(canvas.pixels, onset);
            canvas.pixels.fill(0x161523);
            canvas.directed_clip(center, 1.0, 1.2, &LAUNCH_CLIP, direction);
            assert!(canvas.pixels.iter().all(|&pixel| pixel == 0x161523));
        }
    }

    #[test]
    fn launch_tracks_the_caster_and_disappears_on_expiry_defeat_or_respawn() {
        use wild_magic_core::model::{Effect, FIREBALL_LAUNCH_VISUAL_TIME};
        let mut snapshot = Simulation::default().snapshot();
        snapshot.effects.push(Effect {
            position: snapshot.actors[0].body.position,
            radius: 0.0,
            left: FIREBALL_LAUNCH_VISUAL_TIME,
            duration: FIREBALL_LAUNCH_VISUAL_TIME,
            kind: EffectKind::FireballLaunch {
                direction: Vec2::X,
                slot: 0,
                generation: 0,
            },
        });
        for position in [Vec2::new(-220.0, -233.0), Vec2::new(90.0, -100.0)] {
            snapshot.actors[0].body.position = position;
            let lit = draw(&snapshot, Vec2::ZERO, true);
            let mut plain = snapshot.clone();
            plain.effects.clear();
            let plain = draw(&plain, Vec2::ZERO, true);
            let hand = screen(position + Vec2::X * 23.0);
            let changed: Vec<_> = lit
                .iter()
                .zip(&plain)
                .enumerate()
                .filter(|(_, (a, b))| a != b)
                .collect();
            assert!(!changed.is_empty());
            assert!(changed.iter().all(|(i, _)| {
                (Vec2::new((i % WIDTH) as f32, (i / WIDTH) as f32) - hand).length() < 26.0
            }));
        }
        for mode in 0..3 {
            let mut hidden = snapshot.clone();
            match mode {
                0 => hidden.effects[0].left = 0.0,
                1 => hidden.actors[0].actor.health = 0.0,
                _ => hidden.actors[0].actor.generation += 1,
            }
            let lit = draw(&hidden, Vec2::ZERO, true);
            hidden.effects.clear();
            assert_eq!(lit, draw(&hidden, Vec2::ZERO, true));
        }
    }

    #[test]
    fn fireball_art_keeps_its_bright_head_on_the_projectile_in_every_direction() {
        let center = Vec2::new(640.0, 360.0);
        for velocity in [Vec2::X, -Vec2::X, Vec2::Y, -Vec2::Y, Vec2::ONE] {
            for frame in [0, 17, 45, 95] {
                let mut canvas = Canvas::new();
                canvas.fireball(center, velocity, frame, false);
                let head = canvas.pixels[360 * WIDTH + 640];
                assert!(head >> 16 > 240 && (head >> 8) & 255 > 200);
                let forward = Vec2::new(velocity.x, -velocity.y).normalize();
                let projections: Vec<_> = canvas
                    .pixels
                    .iter()
                    .enumerate()
                    .filter(|(_, pixel)| **pixel != 0x161523)
                    .map(|(index, _)| {
                        (Vec2::new((index % WIDTH) as f32, (index / WIDTH) as f32) - center)
                            .dot(forward)
                    })
                    .collect();
                assert!(
                    projections
                        .iter()
                        .all(|p| *p < 10.0 * fireball_asset::WORLD_SCALE)
                );
                assert!(
                    projections
                        .iter()
                        .any(|p| *p < -15.0 * fireball_asset::WORLD_SCALE)
                );
            }
        }
    }

    #[test]
    fn fireball_pixels_animate_and_reflection_retains_the_flame_with_a_return_marker() {
        let center = Vec2::new(640.0, 360.0);
        let frame = fireball_frame(42, 2.0, 2.5);
        let mut initial = Canvas::new();
        initial.fireball(center, Vec2::X, frame, false);
        let mut advanced = Canvas::new();
        advanced.fireball(center, Vec2::X, fireball_frame(42, 1.75, 2.5), false);
        assert_ne!(initial.pixels, advanced.pixels);
        let mut reflected = Canvas::new();
        reflected.fireball(center, -Vec2::X, frame, true);
        let marker_x = 640 + (10.0 * fireball_asset::WORLD_SCALE) as usize;
        assert_eq!(reflected.pixels[360 * WIDTH + marker_x], GUST);
        assert!(reflected.pixels[360 * WIDTH + 640] >> 16 > 240);
        // Scene edges and zero-velocity presentation must remain safe as well.
        reflected.fireball(Vec2::ZERO, Vec2::ZERO, frame, false);
    }

    #[test]
    fn impact_expands_cools_and_finishes_without_looping() {
        let center = Vec2::new(640.0, 360.0);
        let render = |progress| {
            let mut canvas = Canvas::new();
            canvas.impact(center, 82.0, progress);
            canvas.pixels
        };
        let flash = render(0.0);
        let burst = render(0.10 / 1.10);
        let tail = render(0.82);
        let count = |pixels: &[u32]| pixels.iter().filter(|pixel| **pixel != 0x161523).count();
        assert!(flash[360 * WIDTH + 640] >> 16 > 240);
        assert!(count(&burst) > count(&flash) * 2);
        assert!(count(&tail) < count(&burst));
        assert!(
            count(&render(0.50)) > 0,
            "residue must outlive the initial burst"
        );
        assert_eq!(count(&render(1.0)), 0);
        assert_eq!(count(&render(1.5)), 0);
        let mut small = Canvas::new();
        small.impact(center, 41.0, 0.10 / 1.10);
        assert!(count(&small.pixels) < count(&burst) / 2);
        small.impact(Vec2::ZERO, 82.0, 0.10 / 1.10);
    }

    #[test]
    fn a_real_fireball_hit_replaces_flight_with_an_impact_behind_terrain() {
        use wild_magic_core::model::{Effect, PlayerCommand};
        let mut simulation = Simulation::default();
        simulation.step(PlayerCommand {
            aim_world: Vec2::new(-220.0, -1000.0),
            cast: true,
            ..Default::default()
        });
        for _ in 0..30 {
            let snapshot = simulation.snapshot();
            if snapshot
                .effects
                .iter()
                .any(|effect| matches!(effect.kind, EffectKind::Explosion))
            {
                assert!(snapshot.projectiles.is_empty());
                let impact = snapshot
                    .effects
                    .iter()
                    .find(|effect| matches!(effect.kind, EffectKind::Explosion))
                    .unwrap();
                assert_eq!(
                    impact.duration,
                    wild_magic_core::model::FIREBALL_IMPACT_VISUAL_TIME
                );
                assert_eq!(impact.radius, snapshot.tuning.fire_radius);
                let frame = draw(&snapshot, Vec2::ZERO, true);
                let mut without_impact = snapshot.clone();
                without_impact.effects.clear();
                assert_ne!(frame, draw(&without_impact, Vec2::ZERO, true));
                // At the floor center, opaque terrain must occlude the blast.
                let mut over_floor = without_impact.clone();
                over_floor.effects.push(Effect {
                    position: Vec2::new(0.0, -280.0),
                    radius: 82.0,
                    left: 0.98,
                    duration: 1.10,
                    kind: EffectKind::Explosion,
                });
                let covered = draw(&over_floor, Vec2::ZERO, true);
                let bare = draw(&without_impact, Vec2::ZERO, true);
                for y in 625..655 {
                    for x in 580..700 {
                        assert_eq!(covered[y * WIDTH + x], bare[y * WIDTH + x]);
                    }
                }
                return;
            }
            simulation.step(PlayerCommand::default());
        }
        panic!("downward Fireball never produced a ground impact");
    }

    #[test]
    fn attached_fire_embers_follow_the_player_when_the_body_moves() {
        let mut snapshot = Simulation::default().snapshot();
        for position in [Vec2::new(-220.0, -233.0), Vec2::new(90.0, -100.0)] {
            snapshot.actors[0].body.position = position;
            snapshot.actors[0].actor.hit_flash = 0.0;
            snapshot.actors[0].actor.fire_hit_left = 0.35;
            let with_embers = draw(&snapshot, Vec2::ZERO, true);
            snapshot.actors[0].actor.fire_hit_left = 0.0;
            let plain = draw(&snapshot, Vec2::ZERO, true);
            let center = screen(position);
            let changed: Vec<_> = with_embers
                .iter()
                .zip(&plain)
                .enumerate()
                .filter(|(_, (a, b))| a != b)
                .map(|(index, _)| {
                    Vec2::new((index % WIDTH) as f32, (index / WIDTH) as f32) - center
                })
                .collect();
            assert!(!changed.is_empty());
            assert!(
                changed
                    .iter()
                    .all(|p| p.x.abs() < 32.0 && (-64.0..32.0).contains(&p.y))
            );
            assert!(
                changed
                    .iter()
                    .any(|p| p.x.abs() < 13.0 && (-8.0..23.0).contains(&p.y)),
                "some ember flecks must cling to the clothing"
            );
        }
    }
}
