//! noplay: a contemplative game in which nobody has to play.
//!
//! A tiny being, half single cell and half machine, drifts through a 2D world seen from above. It
//! meets other small organisms and assimilates them: each one becomes a part of it, placed in
//! harmony with the parts it already has (radial symmetry, a shared palette), rather than just
//! making it bigger. By default it lives on its own (noplay); a click or a finger steers it once
//! play is switched on.

// Bevy systems take queries whose types clippy finds complex; that is how Bevy is written.
#![allow(clippy::type_complexity)]

mod background;
mod bridge;
mod creatures;
mod draw;
mod organism;
mod rng;
mod save;
mod shape;
#[cfg(not(target_arch = "wasm32"))]
mod update;
#[cfg(not(target_arch = "wasm32"))]
mod window_icon;

use bevy::camera::{Hdr, ScalingMode};
use bevy::core_pipeline::tonemapping::Tonemapping;
use bevy::post_process::bloom::Bloom;
use bevy::prelude::*;
use bevy::window::WindowResolution;

/// The deep water the world floats in.
const WATER: Color = Color::srgb(0.012, 0.03, 0.045);

fn main() {
    #[cfg(not(target_arch = "wasm32"))]
    {
        update::on_launch();
        update::look_in_background();
        bridge::speed_from_env();
    }
    let mut app = App::new();
    #[cfg(not(target_arch = "wasm32"))]
    app.add_plugins(window_icon::WindowIconPlugin);
    app.insert_resource(ClearColor(WATER))
        .add_plugins(DefaultPlugins.set(WindowPlugin {
            primary_window: Some(Window {
                title: "No Play".into(),
                resolution: WindowResolution::new(1280, 800),
                canvas: Some("#game".into()),
                fit_canvas_to_parent: true,
                prevent_default_event_handling: true,
                ..default()
            }),
            ..default()
        }))
        .insert_resource(rng::Rng::new(bridge::seed()))
        .insert_resource(organism::Control::default())
        .add_systems(Startup, (setup_camera, draw::setup_gizmos))
        .add_systems(First, (follow_speed, cap_density))
        .add_plugins((
            background::BackgroundPlugin,
            organism::OrganismPlugin,
            creatures::CreaturesPlugin,
            draw::RipplesPlugin,
        ))
        .run();
}

fn setup_camera(mut commands: Commands) {
    commands.spawn((
        Camera2d,
        Hdr,
        Tonemapping::None,
        Bloom {
            intensity: 0.22,
            ..Bloom::NATURAL
        },
        Projection::Orthographic(OrthographicProjection {
            scaling_mode: ScalingMode::AutoMin {
                min_width: 1000.0,
                min_height: 1000.0,
            },
            ..OrthographicProjection::default_2d()
        }),
    ));
}

fn follow_speed(mut time: ResMut<Time<Virtual>>) {
    let speed = bridge::speed();
    if time.relative_speed() != speed {
        time.set_relative_speed(speed);
    }
}

/// Phones have screens of 3 or more device pixels per CSS pixel: drawn at that density, with the
/// bloom, the game would heat the phone for lines no one can tell apart. On the web it draws at
/// 2 pixels per CSS pixel at most, whatever the screen, and follows the density as it changes
/// (a rotation, a zoom, the page moved to another screen).
fn cap_density(mut windows: Query<&mut Window>) {
    if !cfg!(target_arch = "wasm32") {
        return;
    }
    for mut window in &mut windows {
        let wanted = window.resolution.base_scale_factor().clamp(1.0, 2.0);
        if window.resolution.scale_factor_override() != Some(wanted) {
            window.resolution.set_scale_factor_override(Some(wanted));
        }
    }
}
