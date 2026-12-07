import javax.xml.parsers.*;
import org.xml.sax.*;
import org.xml.sax.helpers.DefaultHandler;
import java.io.*;

/**
 * bug C 离线矩阵（修正 XsdRepro 的 case2 缺陷：原版在 main 里未设系统属性，
 * -D 必须经独立 JVM 启动参数传入才可判定是否压过 FSP）。
 *
 * 编译: javac -d . XsdRepro2.java
 * 四 case（各自独立 JVM，persistence.xml 路径作参数）:
 *   case1  java XsdRepro2 <xml>                                  # FSP on, 无属性  → 期望 FAILED（复刻服务器）
 *   case2a java -Djavax.xml.accessExternalSchema=all XsdRepro2 <xml>   # javax 前缀能否压过 FSP
 *   case2b java -Djakarta.xml.accessExternalSchema=all XsdRepro2 <xml> # jakarta 前缀（JDK 21 读哪个待定）
 *   case4  java -Dxsd.fsp=off XsdRepro2 <xml>                    # 无 FSP → 期望 PARSE OK
 */
public class XsdRepro2 {
    public static void main(String[] a) throws Exception {
        SAXParserFactory f = SAXParserFactory.newInstance();
        f.setNamespaceAware(true);
        f.setValidating(true);
        boolean fsp = !"off".equals(System.getProperty("xsd.fsp"));
        if (fsp) {
            f.setFeature("http://javax.xml.XMLConstants/feature/secure-processing", true);
        }
        try {
            SAXParser p = f.newSAXParser();
            p.setProperty("http://java.sun.com/xml/jaxp/properties/schemaLanguage",
                    "http://www.w3.org/2001/XMLSchema");
            XMLReader r = p.getXMLReader();
            r.setErrorHandler(new DefaultHandler() {
                public void error(SAXParseException e) { throw new RuntimeException(e.getMessage()); }
                public void fatalError(SAXParseException e) { throw new RuntimeException(e.getMessage()); }
            });
            r.parse(new InputSource(new FileInputStream(a[0])));
            System.out.println("PARSE OK (fsp=" + fsp + ")");
        } catch (Exception e) {
            System.out.println("FAILED (fsp=" + fsp + "): " + firstLine(e.getMessage()));
        }
    }

    static String firstLine(String s) {
        if (s == null) {
            return "(null)";
        }
        int i = s.indexOf('\n');
        return i < 0 ? s : s.substring(0, i);
    }
}
