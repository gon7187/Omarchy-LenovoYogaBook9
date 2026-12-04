// Explicit live-test helper: touches only the focused Yoga GTK test window.
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/version.h>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include "hypr-compat.hpp"
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/devices/ITouch.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/state/MonitorState.hpp>
#include <string>

static PHLMONITORREF source;
static WP<ITouch> sensor;
static double y;
static uint32_t stamp=10000;
APICALL EXPORT std::string PLUGIN_API_VERSION() { return HYPRLAND_API_VERSION; }
APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    if (std::string(__hyprland_api_get_hash())!=__hyprland_api_get_client_hash()) throw std::runtime_error("Test helper ABI mismatch");
    HyprlandAPI::registerHyprCtlCommand(handle,YogaHypr::command("yoga-test-edge",false,[](const std::string& request) -> std::string {
        const auto window=Desktop::focusState()->window();
        if (!window || (YogaHypr::appId(window)!="org.gon7187.YogaTabletKeyboardTest" && YogaHypr::appId(window)!="org.gon7187.YogaTitlebarInputTest")) return "Refusing: focus the test window";
        const auto action=request.substr(request.find(' ')+1);
        stamp+=30;
        if (action=="down" || action=="client" || action=="gap") {
            source=window->m_monitor;
            const auto monitor=source.lock();
            if (!monitor) return "No monitor";
            const auto pos=window->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
            const auto size=window->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
            y=(pos.y+12-monitor->m_position.y)/monitor->m_size.y;
            const double x=action=="client" ? 20 : size.x-(action=="gap" ? 35 : 50);
            for (const auto& device:g_pInputManager->m_touches) if(device->m_boundOutput==monitor->m_name) {
                sensor=device;
                g_pInputManager->onTouchDown({.timeMs=stamp,.touchID=0,.pos={(pos.x+x-monitor->m_position.x)/monitor->m_size.x,y},.device=device});
                g_pSeatManager->sendTouchFrame();return "ok";
            }
            return "No touchscreen";
        }
        if (!sensor) return "No test contact";
        if(action=="up") {
            YogaHypr::endTouch({.timeMs=stamp,.touchID=0},sensor.lock()); sensor.reset();
            g_pSeatManager->sendTouchFrame();source.reset();return "ok";
        }
        const auto monitor=source.lock();
        if(!monitor) return "No test contact";
        const double edge=monitor->m_position.x<450 ? .995 : .005;
        const double x=action=="edge" ? edge : action=="jitter" ? (edge<.5 ? .01 : .99) : .5;
        YogaHypr::moveTouch({.timeMs=stamp,.touchID=0,.pos={x,y}},sensor.lock());
        g_pSeatManager->sendTouchFrame();return "ok";
    }));
    return {"yoga-touch-transfer-test","Own-window touch replay","local","0.1"};
}
APICALL EXPORT void PLUGIN_EXIT() {}
