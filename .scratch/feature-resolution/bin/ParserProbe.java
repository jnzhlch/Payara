import com.sun.enterprise.universal.xml.MiniXmlParser;
import java.io.File;

public class ParserProbe {
    public static void main(String[] a) {
        try {
            new MiniXmlParser(new File(a[0]), a.length > 1 ? a[1] : "bench");
            System.out.println("PARSE OK");
        } catch (Throwable t) {
            System.out.println("THROWN: " + t.getMessage());
            Throwable c = t.getCause();
            while (c != null) { System.out.println("Caused by: " + c.getMessage()); c = c.getCause(); }
        }
    }
}
