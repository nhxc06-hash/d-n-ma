package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.ContractDTO;
import ui.contract.Models.TerminateContractRequest;
import ui.contract.SessionContext;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.event.DocumentEvent;
import javax.swing.event.DocumentListener;
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Dialog Thanh ly hop dong & Quyet toan coc (UC08 / sp_TerminateContract / T08).
 */
public class TerminateContractDialog extends JDialog {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final ContractDTO contract;
    private final Runnable onSuccess;

    private final JTextField returnDateF = new JTextField(FormatUtil.date(LocalDate.now()));
    private final JTextField deductionF = new JTextField("0");
    private final JTextField reasonF = new JTextField();
    private final JLabel refundLbl = new JLabel("—");

    public TerminateContractDialog(Window owner, BackendGateway gateway, SessionContext session,
                                   ContractDTO contract, Runnable onSuccess) {
        super(owner, "Thanh lý hợp đồng " + contract.contractNo(), ModalityType.APPLICATION_MODAL);
        this.gateway = gateway;
        this.session = session;
        this.contract = contract;
        this.onSuccess = onSuccess;

        setSize(520, 440);
        setLocationRelativeTo(owner);

        int unpaidCount = 0, openTickets = 0;
        BigDecimal pendingFees = BigDecimal.ZERO;
        try {
            unpaidCount = gateway.getUnpaidInvoiceCount(session, contract.id());
            openTickets = gateway.getOpenTicketCount(session, contract.id());
            pendingFees = gateway.getPendingDepositDeductionFees(session, contract.id());
        } catch (Exception ignored) {}

        deductionF.setText(pendingFees.toPlainString());

        JPanel checkCard = AppTheme.cardPanel(new GridLayout(3, 1, 0, 4));
        JLabel c1 = new JLabel((unpaidCount == 0 ? "✓ " : "⚠ ") + "Hóa đơn chưa thanh toán đủ: " + unpaidCount);
        c1.setForeground(unpaidCount == 0 ? AppColors.SUCCESS : AppColors.DANGER);
        c1.setFont(AppFonts.SMALL_BOLD);
        JLabel c2 = new JLabel((openTickets == 0 ? "✓ " : "⚠ ") + "Phiếu sự cố đang mở: " + openTickets);
        c2.setForeground(openTickets == 0 ? AppColors.SUCCESS : AppColors.DANGER);
        c2.setFont(AppFonts.SMALL_BOLD);
        JLabel c3 = new JLabel("Chi phí sự cố chờ trừ cọc tối thiểu: " + FormatUtil.vnd(pendingFees));
        c3.setFont(AppFonts.SMALL_BOLD);
        checkCard.add(c1); checkCard.add(c2); checkCard.add(c3);

        JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
        form.setBorder(BorderFactory.createEmptyBorder(12, 0, 12, 0));
        form.add(new JLabel("Tiền cọc hiện giữ:")); form.add(new JLabel(FormatUtil.vnd(contract.depositAmount())));
        form.add(new JLabel("Ngày trả phòng (dd/MM/yyyy):")); form.add(returnDateF);
        form.add(new JLabel("Tổng tiền khấu trừ (VNĐ):")); form.add(deductionF);
        form.add(new JLabel("Lý do khấu trừ:")); form.add(reasonF);
        refundLbl.setFont(AppFonts.SECTION_TITLE);
        refundLbl.setForeground(AppColors.SUCCESS);
        form.add(new JLabel("Số tiền hoàn trả khách:")); form.add(refundLbl);

        deductionF.getDocument().addDocumentListener(new DocumentListener() {
            @Override public void insertUpdate(DocumentEvent e) { calcRefund(); }
            @Override public void removeUpdate(DocumentEvent e) { calcRefund(); }
            @Override public void changedUpdate(DocumentEvent e) { calcRefund(); }
        });
        calcRefund();

        JPanel center = new JPanel(new BorderLayout(0, 8));
        center.setBorder(BorderFactory.createEmptyBorder(16, 22, 8, 22));
        center.add(checkCard, BorderLayout.NORTH);
        center.add(form, BorderLayout.CENTER);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton confirmBtn = AppTheme.dangerButton("Xác nhận thanh lý", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> dispose());
        confirmBtn.addActionListener(e -> submit());
        btns.add(cancel); btns.add(confirmBtn);

        setLayout(new BorderLayout());
        add(center, BorderLayout.CENTER);
        add(btns, BorderLayout.SOUTH);
    }

    private void calcRefund() {
        try {
            BigDecimal ded = ValidationUtil.parseMoney(deductionF.getText());
            BigDecimal ref = contract.depositAmount().subtract(ded);
            refundLbl.setText(FormatUtil.vnd(ref));
            refundLbl.setForeground(ref.signum() < 0 ? AppColors.DANGER : AppColors.SUCCESS);
        } catch (Exception e) {
            refundLbl.setText("Không hợp lệ");
            refundLbl.setForeground(AppColors.DANGER);
        }
    }

    private void submit() {
        try {
            LocalDate ret = ValidationUtil.parseDate(returnDateF.getText(), "Ngày trả phòng");
            BigDecimal ded = ValidationUtil.parseMoney(deductionF.getText());
            if (!DialogUtil.confirmCritical(this, "Xác nhận thanh lý hợp đồng",
                    "Hợp đồng: " + contract.contractNo() + " (Phòng " + contract.roomCode() + ")\n"
                            + "Khấu trừ: " + FormatUtil.vnd(ded) + "\nHoàn cọc: " + FormatUtil.vnd(contract.depositAmount().subtract(ded)),
                    "Sau khi thanh lý, phòng sẽ chuyển về AVAILABLE và không xóa dữ liệu lịch sử.")) {
                return;
            }
            BigDecimal refund = gateway.terminateContract(session,
                    new TerminateContractRequest(contract.id(), ret, ded, reasonF.getText().trim()));
            DialogUtil.success(this, "Đã thanh lý hợp đồng " + contract.contractNo()
                    + ". Số tiền hoàn trả khách: " + FormatUtil.vnd(refund));
            if (onSuccess != null) onSuccess.run();
            dispose();
        } catch (Exception ex) {
            DialogUtil.error(this, ex);
        }
    }
}
