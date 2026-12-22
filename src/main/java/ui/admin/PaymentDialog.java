package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.SessionContext;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;
import java.math.BigDecimal;

/**
 * Dialog Ghi nhan thanh toan hoa don nhieu dot (UC11 / T06 / T07).
 * Bat buoc xac nhan lan 2 vi phieu thu da luu khong sua hoac xoa duoc (BR12).
 */
public class PaymentDialog extends JDialog {
    public PaymentDialog(Window owner, BackendGateway gateway, SessionContext session,
                         InvoiceDTO invoice, Runnable onSuccess) {
        super(owner, "Ghi nhận thanh toán • " + invoice.invoiceNo(), ModalityType.APPLICATION_MODAL);
        setSize(450, 360);
        setLocationRelativeTo(owner);

        BigDecimal remaining = invoice.remainingDebt();
        JTextField amountF = new JTextField(remaining.toPlainString());
        JComboBox<PaymentMethod> methodCb = new JComboBox<>(PaymentMethod.values());
        JTextField noteF = new JTextField();

        JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
        form.setBorder(BorderFactory.createEmptyBorder(18, 22, 10, 22));
        form.add(new JLabel("Phòng / Khách thuê:")); form.add(new JLabel(invoice.roomCode() + " – " + invoice.tenantName()));
        form.add(new JLabel("Tổng hóa đơn:")); form.add(new JLabel(FormatUtil.vnd(invoice.totalAmount())));
        form.add(new JLabel("Đã thanh toán:")); form.add(new JLabel(FormatUtil.vnd(invoice.paidAmount())));
        JLabel remLbl = new JLabel(FormatUtil.vnd(remaining));
        remLbl.setFont(AppFonts.BODY_BOLD);
        remLbl.setForeground(AppColors.DANGER);
        form.add(new JLabel("Dư nợ còn lại:")); form.add(remLbl);
        form.add(new JLabel("Số tiền thu đợt này (VNĐ):")); form.add(amountF);
        form.add(new JLabel("Hình thức:")); form.add(methodCb);
        form.add(new JLabel("Ghi chú:")); form.add(noteF);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.successButton("Xác nhận thu tiền", AppIcons.Name.MONEY);
        cancel.addActionListener(e -> dispose());
        save.addActionListener(e -> {
            try {
                BigDecimal amt = ValidationUtil.parseMoney(amountF.getText());
                String err = ValidationUtil.validatePaymentAmount(amt, remaining);
                if (err != null) throw new IllegalArgumentException(err);
                PaymentMethod pm = (PaymentMethod) methodCb.getSelectedItem();
                if (!DialogUtil.confirmCritical(this, "Xác nhận lập phiếu thu",
                        "Hóa đơn: " + invoice.invoiceNo() + " (Phòng " + invoice.roomCode() + ")\n"
                                + "Số tiền thu: " + FormatUtil.vnd(amt) + " (" + FormatUtil.paymentMethodLabel(pm) + ")\n"
                                + "Dư nợ sau khi thu: " + FormatUtil.vnd(remaining.subtract(amt)),
                        "Phiếu thu sau khi lưu KHÔNG thể sửa hoặc xóa (BR12).")) {
                    return;
                }
                PaymentDTO p = gateway.recordPayment(session, invoice.id(), amt, pm, noteF.getText().trim());
                DialogUtil.success(this, "Đã lập phiếu thu " + p.receiptNo() + ".\nDư nợ còn lại: "
                        + FormatUtil.vnd(remaining.subtract(amt)));
                if (onSuccess != null) onSuccess.run();
                dispose();
            } catch (Exception ex) {
                DialogUtil.error(this, ex);
            }
        });
        btns.add(cancel); btns.add(save);

        setLayout(new BorderLayout());
        add(form, BorderLayout.CENTER);
        add(btns, BorderLayout.SOUTH);
    }
}
