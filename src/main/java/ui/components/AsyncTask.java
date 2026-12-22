package ui.components;

import javax.swing.*;
import java.awt.*;
import java.util.concurrent.Callable;
import java.util.function.Consumer;

/**
 * Thuc thi tac vu bat dong bo bang SwingWorker de khong khoa luong EDT khi goi JDBC.
 */
public final class AsyncTask {
    private AsyncTask() {}

    public static <T> void run(Component owner, Callable<T> task, Consumer<T> onSuccess, Consumer<Throwable> onError) {
        Cursor oldCursor = owner != null ? owner.getCursor() : null;
        if (owner != null) owner.setCursor(Cursor.getPredefinedCursor(Cursor.WAIT_CURSOR));

        new SwingWorker<T, Void>() {
            @Override protected T doInBackground() throws Exception {
                return task.call();
            }

            @Override protected void done() {
                if (owner != null) owner.setCursor(oldCursor != null ? oldCursor : Cursor.getDefaultCursor());
                try {
                    T result = get();
                    if (onSuccess != null) onSuccess.accept(result);
                } catch (Exception ex) {
                    Throwable cause = ex.getCause() != null ? ex.getCause() : ex;
                    if (onError != null) onError.accept(cause);
                    else if (owner != null) DialogUtil.error(owner, cause);
                }
            }
        }.execute();
    }
}
