import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/** 读 jar 内文本条目并按关键字过滤行。用法: java ReadZipText <jar> <条目路径> [关键字...] */
public class ReadZipText {
    public static void main(String[] a) throws Exception {
        try (ZipFile z = new ZipFile(a[0])) {
            ZipEntry e = z.getEntry(a[1]);
            if (e == null) { System.out.println("(条目不存在: " + a[1] + ")"); return; }
            try (BufferedReader r = new BufferedReader(new InputStreamReader(z.getInputStream(e), "UTF-8"))) {
                String line;
                while ((line = r.readLine()) != null) {
                    if (a.length == 2) { System.out.println(line); continue; }
                    for (int i = 2; i < a.length; i++) {
                        if (line.contains(a[i])) { System.out.println(line); break; }
                    }
                }
            }
        }
    }
}
