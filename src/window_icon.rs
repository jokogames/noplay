//! The logo on the window, natively: in the title bar, the taskbar and the window switcher. The
//! executable carries it too (`build.rs`), which is what Explorer and a shortcut show, but a window
//! draws the icon it is given, and Bevy gives none. The browser shows the page's favicon instead.

use bevy::ecs::system::NonSendMarker;
use bevy::prelude::*;
use bevy::winit::WINIT_WINDOWS;

/// The logo as raw RGBA pixels, `SIDE` by `SIDE`: nothing to decode (made with the rest of `logo/`).
const PIXELS: &[u8] = include_bytes!("../logo/icon-64.rgba");
const SIDE: u32 = 64;

pub struct WindowIconPlugin;

impl Plugin for WindowIconPlugin {
    fn build(&self, app: &mut App) {
        app.add_systems(Update, set_icon.run_if(not(resource_exists::<IconSet>)));
    }
}

#[derive(Resource)]
struct IconSet;

/// Once, as soon as winit has made the window: it does not exist on the first frames. Winit keeps
/// its windows on the main thread, where the marker holds this system.
fn set_icon(
    primary: Query<Entity, With<bevy::window::PrimaryWindow>>,
    mut commands: Commands,
    _main_thread: NonSendMarker,
) {
    let Ok(entity) = primary.single() else {
        return;
    };
    WINIT_WINDOWS.with_borrow(|windows| {
        let Some(window) = windows.get_window(entity) else {
            return;
        };
        commands.insert_resource(IconSet);
        match winit::window::Icon::from_rgba(PIXELS.to_vec(), SIDE, SIDE) {
            Ok(icon) => {
                // The title bar's; on Windows the taskbar and the switcher take their own.
                #[cfg(target_os = "windows")]
                {
                    use winit::platform::windows::WindowExtWindows;
                    window.set_taskbar_icon(Some(icon.clone()));
                }
                window.set_window_icon(Some(icon));
            }
            Err(error) => warn!("the window keeps no icon: {error}"),
        }
    });
}

#[cfg(test)]
mod tests {
    #[test]
    fn the_icon_has_the_size_winit_expects() {
        assert_eq!(super::PIXELS.len() as u32, super::SIDE * super::SIDE * 4);
    }
}
