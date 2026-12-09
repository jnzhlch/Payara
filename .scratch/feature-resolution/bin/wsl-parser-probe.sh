#!/usr/bin/env bash
# WSL 里直接调 MiniXmlParser 复现解析异常（拿完整堆栈）
set -u
RUN="/home/zlc/payara-slim-bench/install"
DX="$RUN/domains/bench/config/domain.xml"
MODULES="$RUN/payara7/glassfish/modules"
CU_JAR=$(ls "$MODULES"/common-util*.jar 2>/dev/null | head -1)
echo "common-util: $CU_JAR"
cat > /tmp/ParserProbe.java <<'EOF'
import com.sun.enterprise.universal.xml.MiniXmlParser;
import java.io.File;
public class ParserProbe {
    public static void main(String[] a) {
        try {
            MiniXmlParser p = new MiniXmlParser(new File(a[0]), "bench");
            System.out.println("PARSE OK");
            System.out.println("adminListener port=" + p.getAdminListenerPort());
        } catch (Throwable t) {
            System.out.println("THROWN: " + t);
            StackTraceElement[] st = t.getStackTrace();
            for (int i = 0; i < Math.min(st.length, 8); i++) System.out.println("  at " + st[i]);
            Throwable c = t.getCause();
            while (c != null) { System.out.println("Caused by: " + c); c = c.getCause(); }
        }
    }
}
EOF
javac -cp "$CU_JAR" -d /tmp /tmp/ParserProbe.java 2>&1 | head -3
java -cp "/tmp:$CU_JAR" ParserProbe "$DX" 2>&1 | head -14
