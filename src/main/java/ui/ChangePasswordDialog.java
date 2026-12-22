package ui;

import ui.components.AsyncTask;
import ui.components.DialogUtil;
import ui.contract.BackendGateway;
import ui.contract.SessionContext;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;

/**
 * Hop thoai doi mat khau (UC01 A2).
 */
public class ChangePasswordDialog extends JDialog {
    private final JPasswordField oldField = new JPasswordField(20);
    private final JPasswordField newField = new JPasswordField(20);
    private final JPasswordField confirmField = new JPasswordField(20);

    public ChangePasswordDialog(Window owner, BackendGateway gateway, SessionContext session) {
        super(owner, "Đổi mật khẩu tài khoản", ModalityType.APPLICATION_MODAL);
        setSize(420, 310);
        setLocationRelativeTo(owner);
        setResizable(false);

        JPanel root = new JPanel(new BorderLayout(0, 14));
        root.setBorder(BorderFactory.createEmptyBorder(20, 24, 18, 24));

        JPanel form = new JPanel(new GridLayout(6, 1, 0, 6));
        JLabel l1 = new JLabel("Mật khẩu hiện tại"); l1.setFont(AppFonts.SMALL_BOLD);
        JLabel l2 = new JLabel("Mật khẩu mới (tối thiểu 6 ký tự)"); l2.setFont(AppFonts.SMALL_BOLD);
        JLabel l3 = new JLabel("Xác nhận mật khẩu mới"); l3.setFont(AppFonts.SMALL_BOLD);
        form.add(l1); form.add(oldField);
        form.add(l2); form.add(newField);
        form.add(l3); form.add(confirmField);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 0));
        JButton cancelBtn = AppTheme.secondaryButton("Hủy", null);
        JButton saveBtn = AppTheme.primaryButton("Cập nhật mật khẩu", AppIcons.Name.KEY);
        cancelBtn.addActionListener(e -> dispose());
        saveBtn.addActionListener(e -> {
            String o = new String(oldField.getPassword());
            String n = new String(newField.getPassword());
            String c = new String(confirmField.getPassword());
            if (o.isEmpty() || n.isEmpty()) {
                DialogUtil.warning(this, "Vui lòng nhập đủ thông tin.");
                return;
            }
            if (n.length() < 6) {
                DialogUtil.warning(this, "Mật khẩu mới phải có ít nhất 6 ký tự.");
                return;
            }
            if (!n.equals(c)) {
                DialogUtil.warning(this, "Mật khẩu xác nhận không khớp.");
                return;
            }
            AsyncTask.run(this,
                    () -> { gateway.changePassword(session, o, n); return null; },
                    r -> {
                        DialogUtil.success(this, "Đổi mật khẩu thành công.");
                        dispose();
                    },
                    ex -> DialogUtil.error(this, ex));
        });
        btns.add(cancelBtn);
        btns.add(saveBtn);

        root.add(form, BorderLayout.CENTER);
        root.add(btns, BorderLayout.SOUTH);
        setContentPane(root);
    }
}
