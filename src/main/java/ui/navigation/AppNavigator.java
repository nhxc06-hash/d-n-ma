package ui.navigation;

import ui.contract.SessionContext;
import ui.contract.ServiceException;

import javax.swing.*;
import java.awt.*;
import java.util.EnumMap;
import java.util.Map;
import java.util.function.Consumer;

/**
 * He thong dieu huong CardLayout co kiem soat RBAC guard (chan truy cap trai quyen T09/T10).
 */
public class AppNavigator {
    private final SessionContext session;
    private final CardLayout cardLayout;
    private final JPanel container;
    private final Map<Route, JComponent> screens = new EnumMap<>(Route.class);
    private final Map<Route, Runnable> refreshHooks = new EnumMap<>(Route.class);
    private Consumer<Route> onRouteChanged;
    private Route currentRoute;

    public AppNavigator(SessionContext session, CardLayout cardLayout, JPanel container) {
        this.session = session;
        this.cardLayout = cardLayout;
        this.container = container;
    }

    public void register(Route route, JComponent screen, Runnable onEnterRefresh) {
        screens.put(route, screen);
        if (onEnterRefresh != null) {
            refreshHooks.put(route, onEnterRefresh);
        }
        container.add(screen, route.name());
    }

    public void setOnRouteChanged(Consumer<Route> listener) {
        this.onRouteChanged = listener;
    }

    public Route getCurrentRoute() {
        return currentRoute;
    }

    public boolean navigate(Route route) throws ServiceException {
        if (!route.isAllowedFor(session.getRole())) {
            throw new ServiceException(229,
                    "Vai trò " + session.getRoleDisplay() + " không có quyền truy cập mục \"" + route.getLabel() + "\".");
        }
        if (!screens.containsKey(route)) {
            return false;
        }
        cardLayout.show(container, route.name());
        currentRoute = route;
        Runnable hook = refreshHooks.get(route);
        if (hook != null) hook.run();
        if (onRouteChanged != null) onRouteChanged.accept(route);
        return true;
    }

    public void refreshCurrent() {
        if (currentRoute != null) {
            Runnable hook = refreshHooks.get(currentRoute);
            if (hook != null) hook.run();
        }
    }
}
