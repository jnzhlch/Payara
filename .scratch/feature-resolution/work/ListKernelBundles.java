import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/** 读 jar 内 META-INF/payara/kernel-bundles.txt。用法: java ListKernelBundles <jar路径> [关键字...] */
public class ListKernelBundles {
    public static void main(String[] a) throws Exception {
        try (ZipFile z = new ZipFile(a[0])) {
            ZipEntry e = z.getEntry("META-INF/payara/kernel-bundles.txt");
            if (e == null) { System.out.println("(kernel-bundles.txt 不存在)"); return; }
            try (BufferedReader r = new BufferedReader(new InputStreamReader(z.getInputStream(e), "UTF-8"))) {
                String line;
                while ((line = r.readLine()) != null) {
                    boolean hit = false;
                    for (int i = 1; i < a.length; i++) {
                        if (line.contains(a[i])) { hit = true; break; }
                    }
                    if (a.length == 1 || hit) { System.out.println(line); }
                }
            }
        }
    }
}
