import ui.LoginDialog;
import ui.MainFrame;
import ui.contract.BackendGateway;
import ui.mock.MockBackendAdapter;
import ui.theme.AppTheme;

import javax.swing.*;

/**
 * Diem khoi chay ung dung Quan ly chuoi nha tro (Java Swing + FlatLaf).
 *
 * Luu y tich hop voi Xuan Bac:
 * Hien tai Phase 1 su dung MockBackendAdapter (du lieu gia lap) de kiem thu giao dien doc lap.
 * Khi Backend JDBC hoan thanh, chi can thay the doi tuong gateway ben duoi bang adapter JDBC
 * trien khai ui.contract.BackendGateway ma khong can sua cac man hinh ui/*.
 */
public class Main {
    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> {
            AppTheme.setup(false); // Light Enterprise mac dinh; ho tro chuyen Dark ngay tren giao dien
            BackendGateway gateway = java.util.Arrays.asList(args).contains("--demo") ? new MockBackendAdapter() : backend.JdbcGateway.create();
            openLogin(gateway);
        });
    }

    private static void openLogin(BackendGateway gateway) {
        LoginDialog login = new LoginDialog(gateway, session -> {
            MainFrame main = new MainFrame(gateway, session, () -> openLogin(gateway));
            main.setVisible(true);
        });
        login.setVisible(true);
    }
}

