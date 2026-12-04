#pragma once
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/devices/ITouch.hpp>

#if __has_include(<hyprland/src/desktop/view/window/Window.hpp>)
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/layout/target/WindowTarget.hpp>
#else
#include <hyprland/src/desktop/view/Window.hpp>
#include <hyprland/src/layout/target/Target.hpp>
#endif

namespace YogaHypr {
#if __has_include(<hyprland/src/desktop/view/window/Window.hpp>)
inline auto target(PHLWINDOW window) { return window->windowTarget(); }
inline auto appId(PHLWINDOW window) { return window->metadata().appID(); }
template<class Handler>
auto command(std::string name, bool exact, Handler handler) {
    return IPC::Socket1::SCommand{std::move(name), exact ? IPC::Socket1::COMMAND_MATCH_EXACT : IPC::Socket1::COMMAND_MATCH_PREFIX,
        [handler](const IPC::Socket1::SRequest& request) { return handler(request.command); }};
}
inline void moveTouch(ITouch::SMotionEvent event, SP<ITouch> device) { g_pInputManager->onTouchMove(event, device); }
inline void endTouch(ITouch::SUpEvent event, SP<ITouch> device) { g_pInputManager->onTouchUp(event, device); }
#else
inline auto target(PHLWINDOW window) { return window->m_target; }
inline auto appId(PHLWINDOW window) { return window->m_class; }
template<class Handler>
auto command(std::string name, bool exact, Handler handler) {
    return SHyprCtlCommand{std::move(name), exact, [handler](eHyprCtlOutputFormat, std::string request) { return handler(request); }};
}
inline void moveTouch(ITouch::SMotionEvent event, SP<ITouch>) { g_pInputManager->onTouchMove(event); }
inline void endTouch(ITouch::SUpEvent event, SP<ITouch>) { g_pInputManager->onTouchUp(event); }
#endif
}
