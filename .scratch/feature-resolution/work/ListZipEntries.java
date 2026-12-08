import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.util.Enumeration;

/** 列 jar 内含关键字的条目。用法: java ListZipEntries <jar路径> <关键字> [...] */
public class ListZipEntries {
    public static void main(String[] a) throws Exception {
        try (ZipFile z = new ZipFile(a[0])) {
            Enumeration<? extends ZipEntry> en = z.entries();
            while (en.hasMoreElements()) {
                String name = en.nextElement().getName();
                for (int i = 1; i < a.length; i++) {
                    if (name.contains(a[i])) { System.out.println(name); break; }
                }
            }
        }
    }
}
