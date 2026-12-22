package ui.contract;

/**
 * Ngoai le chuan hoa giua Backend (Xuan Bac) va UI (Long Dung).
 * Mang ma loi SQL Server (50001-50160, 2601, 547, 229) de UI hien thi ro rang.
 */
public class ServiceException extends Exception {
    private final int errorCode;

    public ServiceException(int errorCode, String message) {
        super(message);
        this.errorCode = errorCode;
    }

    public ServiceException(String message) {
        this(0, message);
    }

    public ServiceException(int errorCode, String message, Throwable cause) {
        super(message, cause);
        this.errorCode = errorCode;
    }

    public int getErrorCode() {
        return errorCode;
    }

    public String getDisplayMessage() {
        if (errorCode > 0) {
            return getMessage() + " (Mã lỗi: " + errorCode + ")";
        }
        return getMessage();
    }
}
