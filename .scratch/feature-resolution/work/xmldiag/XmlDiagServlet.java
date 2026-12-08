import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import javax.xml.parsers.SAXParserFactory;
import java.io.IOException;
import java.io.PrintWriter;

/** bug C 诊断: 服务器内 JAXP 实现来源（PLAN.md 2026-12-08） */
@WebServlet("/diag")
public class XmlDiagServlet extends HttpServlet {
    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setContentType("text/plain");
        PrintWriter w = resp.getWriter();
        SAXParserFactory f = SAXParserFactory.newInstance();
        w.println("factory=" + f.getClass().getName());
        ClassLoader cl = f.getClass().getClassLoader();
        w.println("factoryCL=" + cl);
        if (cl != null && cl.getParent() != null) {
            w.println("factoryCL.parent=" + cl.getParent());
        }
        w.println("javax.xml.accessExternalSchema=" + System.getProperty("javax.xml.accessExternalSchema"));
        w.println("jakarta.xml.accessExternalSchema=" + System.getProperty("jakarta.xml.accessExternalSchema"));
        w.println("TCCL=" + Thread.currentThread().getContextClassLoader());
        try {
            f.setFeature("http://javax.xml.XMLConstants/feature/secure-processing", true);
            w.println("FSP set=ok");
        } catch (Exception e) {
            w.println("FSP set=FAIL " + e);
        }
        // 复刻服务器校验路径的关键观察: validating+schemaLanguage 下的真实解析
        try {
            f.setNamespaceAware(true);
            f.setValidating(true);
            javax.xml.parsers.SAXParser p = f.newSAXParser();
            p.setProperty("http://java.sun.com/xml/jaxp/properties/schemaLanguage", "http://www.w3.org/2001/XMLSchema");
            org.xml.sax.XMLReader r = p.getXMLReader();
            w.println("reader=" + r.getClass().getName());
        } catch (Exception e) {
            w.println("parser setup FAIL " + e);
        }
    }
}
