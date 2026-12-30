package org.krmdemo.thtool.nativeimage;

import org.graalvm.nativeimage.hosted.Feature;
import org.graalvm.nativeimage.hosted.RuntimeReflection;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.net.URI;
import java.nio.file.FileSystem;
import java.nio.file.FileSystems;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Stream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Prepares the native binary of th-tool (GraalVM native-image) for templates that call any public method.
 * <p>
 * A template reaches objects through OGNL, which finds and calls their methods by reflection, and a native binary
 * allows reflection only on what was registered when it was built. The tracing agent (see
 * {@code README.md} of krm-demo/th-tool-native) registers what the examples of th-tool use; this feature registers the rest
 * a template may touch:
 * <ul>
 *     <li>every class of {@code org.krmdemo} (th-tool, core-utils): all its constructors, methods, fields and record
 *         components, so templates and Jackson (dumps as JSON or YAML) see them as on the JVM;</li>
 *     <li>the public classes of the JDK packages that values of templates come from ({@link #JDK_PACKAGES}) and of a few
 *         packages of the libraries ({@link #LIBRARY_PACKAGES}): their public constructors, methods and fields.</li>
 * </ul>
 * It is used only by native-image ({@code --features} in {@code META-INF/native-image/io.github.krm-demo/th-tool/native-image.properties})
 * and never loaded on the JVM.
 */
public final class ThToolFeature implements Feature {

    /** packages whose classes are registered completely (with their subpackages) */
    static final List<String> OWN_PACKAGES = List.of("org.krmdemo.");

    /** packages of the JDK (without subpackages) whose public classes are registered */
    static final Set<String> JDK_PACKAGES = Set.of(
        "java.lang", "java.math", "java.net", "java.nio.file", "java.time", "java.time.format", "java.time.temporal",
        "java.util", "java.util.regex", "java.util.stream");

    /**
     * packages of the libraries (without subpackages) whose public classes are registered: th-tool 21.100 and newer
     * use Jackson 3 ({@code tools.jackson}), older releases Jackson 2 ({@code com.fasterxml.jackson}); a package
     * that is not on the class path registers nothing
     */
    static final Set<String> LIBRARY_PACKAGES = Set.of(
        "org.thymeleaf.expression",
        "tools.jackson.databind", "tools.jackson.databind.node",
        "com.fasterxml.jackson.databind", "com.fasterxml.jackson.databind.node");

    @Override
    public String getDescription() {
        return "Reflection for the templates of th-tool: org.krmdemo classes and common JDK types";
    }

    @Override
    public void beforeAnalysis(BeforeAnalysisAccess access) {
        Set<String> names = new TreeSet<>();
        for (Path entry : access.getApplicationClassPath()) {
            names.addAll(classNames(entry));
        }
        names.addAll(jdkClassNames());
        int count = 0;
        for (String name : names) {
            Class<?> type = access.findClassByName(name);
            if (type != null && register(type, isOwn(name))) {
                count++;
            }
        }
        System.out.println("[th-tool] reflection for " + count + " classes of templates");
    }

    private static boolean isOwn(String className) {
        return OWN_PACKAGES.stream().anyMatch(className::startsWith);
    }

    private static boolean register(Class<?> type, boolean own) {
        try {
            if (own) {
                RuntimeReflection.register(type);
                RuntimeReflection.register(type.getDeclaredConstructors());
                RuntimeReflection.register(type.getDeclaredMethods());
                RuntimeReflection.register(type.getDeclaredFields());
                RuntimeReflection.register(type.getMethods());
                RuntimeReflection.register(type.getFields());
                RuntimeReflection.registerAllDeclaredClasses(type);
                if (type.isRecord()) {
                    RuntimeReflection.registerAllRecordComponents(type);
                }
            } else {
                if (!java.lang.reflect.Modifier.isPublic(type.getModifiers())) {
                    return false;
                }
                RuntimeReflection.register(type);
                RuntimeReflection.register(type.getConstructors());
                RuntimeReflection.register(type.getMethods());
                RuntimeReflection.register(type.getFields());
            }
            return true;
        } catch (LinkageError ex) {
            // a class that refers to a library which is not on the class path (an optional dependency)
            return false;
        }
    }

    /** the names of the classes in a jar or a directory of the class path that belong to the packages above */
    private static Set<String> classNames(Path entry) {
        Set<String> names = new TreeSet<>();
        if (Files.isDirectory(entry)) {
            try (Stream<Path> files = Files.walk(entry)) {
                files.map(f -> entry.relativize(f).toString().replace('\\', '/')).forEach(f -> addClass(names, f));
            } catch (IOException ex) {
                throw new UncheckedIOException(ex);
            }
        } else if (entry.toString().endsWith(".jar") && Files.isRegularFile(entry)) {
            try (ZipFile jar = new ZipFile(entry.toFile())) {
                jar.stream().map(ZipEntry::getName).forEach(f -> addClass(names, f));
            } catch (IOException ex) {
                throw new UncheckedIOException(ex);
            }
        }
        return names;
    }

    private static void addClass(Set<String> names, String file) {
        if (!file.endsWith(".class") || file.endsWith("module-info.class") || file.endsWith("package-info.class")
            || file.startsWith("META-INF/")) {
            return;
        }
        String name = file.substring(0, file.length() - ".class".length()).replace('/', '.');
        if (isOwn(name) || LIBRARY_PACKAGES.contains(packageOf(name))) {
            names.add(name);
        }
    }

    /** the classes of {@link #JDK_PACKAGES}, read from the runtime image of the JDK that runs native-image */
    private static Set<String> jdkClassNames() {
        Set<String> names = new TreeSet<>();
        FileSystem jrt = FileSystems.getFileSystem(URI.create("jrt:/"));
        for (String pkg : JDK_PACKAGES) {
            Path dir = jrt.getPath("modules", "java.base", pkg.replace('.', '/'));
            if (!Files.isDirectory(dir)) {
                continue;
            }
            try (Stream<Path> files = Files.list(dir)) {
                files.map(f -> f.getFileName().toString())
                    .filter(f -> f.endsWith(".class") && !f.equals("package-info.class"))
                    .forEach(f -> names.add(pkg + "." + f.substring(0, f.length() - ".class".length())));
            } catch (IOException ex) {
                throw new UncheckedIOException(ex);
            }
        }
        return names;
    }

    private static String packageOf(String className) {
        int dot = className.lastIndexOf('.');
        return dot < 0 ? "" : className.substring(0, dot);
    }
}
