import java.io.File;
import java.util.Enumeration;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/** 遍历目录下所有 jar, 打印含指定条目关键字的 jar 与条目。
 *  用法: java SearchJars <目录> <条目关键字> [...] */
public class SearchJars {
    public static void main(String[] a) throws Exception {
        File dir = new File(a[0]);
        File[] jars = dir.listFiles((d, n) -> n.endsWith(".jar"));
        if (jars == null) { System.out.println("(无 jar)"); return; }
        for (File j : jars) {
            try (ZipFile z = new ZipFile(j)) {
                Enumeration<? extends ZipEntry> en = z.entries();
                while (en.hasMoreElements()) {
                    String name = en.nextElement().getName();
                    for (int i = 1; i < a.length; i++) {
                        if (name.contains(a[i])) {
                            System.out.println(j.getName() + " -> " + name);
                        }
                    }
                }
            } catch (Exception e) {
                // 跳过坏 jar
            }
        }
    }
}
