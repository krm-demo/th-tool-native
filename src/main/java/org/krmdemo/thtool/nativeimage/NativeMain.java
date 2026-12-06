package org.krmdemo.thtool.nativeimage;

import org.krmdemo.thtool.ThymeleafTool;

/**
 * The entry point of the native binary: {@link ThymeleafTool#main} after one fix of the environment.
 * <p>
 * A native binary has no JDK directory, so {@code java.home} is not set, and th-tool releases before 21.36 fail on it
 * in {@code ${cu.rt}} and the example {@code runtime-info}. Since 21.36 core-utils itself shows {@code (native)}
 * there; this launcher sets the same value, so that the binaries of the older releases behave the same.
 */
public final class NativeMain {

    private NativeMain() {
    }

    /**
     * @param args the command line of th-tool
     */
    public static void main(String... args) {
        if (System.getProperty("java.home") == null) {
            System.setProperty("java.home", "(native)");
        }
        ThymeleafTool.main(args);
    }
}
