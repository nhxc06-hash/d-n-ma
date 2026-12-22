package ui.components;

import ui.contract.ServiceException;

import javax.swing.*;
import java.awt.*;

/**
 * Hop thoai thong bao va xac nhan chuan hoa tieng Viet.
 */
public final class DialogUtil {
    private DialogUtil() {}

    public static void info(Component parent, String title, String message) {
        JOptionPane.showMessageDialog(parent, message, title, JOptionPane.INFORMATION_MESSAGE);
    }

    public static void success(Component parent, String message) {
        JOptionPane.showMessageDialog(parent, message, "Thành công", JOptionPane.INFORMATION_MESSAGE);
    }

    public static void warning(Component parent, String message) {
        JOptionPane.showMessageDialog(parent, message, "Cảnh báo", JOptionPane.WARNING_MESSAGE);
    }

    public static void error(Component parent, String message) {
        JOptionPane.showMessageDialog(parent, message, "Lỗi thao tác", JOptionPane.ERROR_MESSAGE);
    }

    public static void error(Component parent, Throwable ex) {
        if (ex instanceof ServiceException se) {
            JOptionPane.showMessageDialog(parent, se.getDisplayMessage(), "Không thể thực hiện", JOptionPane.ERROR_MESSAGE);
        } else {
            JOptionPane.showMessageDialog(parent,
                    ex.getMessage() != null ? ex.getMessage() : "Đã xảy ra lỗi không xác định.",
                    "Lỗi hệ thống", JOptionPane.ERROR_MESSAGE);
        }
    }

    public static boolean confirm(Component parent, String title, String message) {
        int res = JOptionPane.showConfirmDialog(parent, message, title,
                JOptionPane.YES_NO_OPTION, JOptionPane.QUESTION_MESSAGE);
        return res == JOptionPane.YES_OPTION;
    }

    /** Xac nhan nguy hiem cho giao dich khong the hoan tac (Thu tien, Thanh ly, Huy hoa don). */
    public static boolean confirmCritical(Component parent, String title, String summary, String warningNote) {
        Object[] options = {"Xác nhận thực hiện", "Hủy bỏ"};
        int res = JOptionPane.showOptionDialog(parent,
                summary + "\n\nLưu ý: " + warningNote,
                title,
                JOptionPane.YES_NO_OPTION,
                JOptionPane.WARNING_MESSAGE,
                null,
                options,
                options[1]);
        return res == 0;
    }
}
