#!/usr/bin/env bash
# WSL MiniXmlParser 复现探针 v2（去掉不存在的方法, 只验证解析是否抛异常）
set -u
RUN="/home/zlc/payara-slim-bench/install"
DX="$RUN/domains/bench/config/domain.xml"
MODULES="$RUN/payara7/glassfish/modules"
CU_JAR=$(ls "$MODULES"/common-util*.jar 2>/dev/null | head -1)
cat > /tmp/ParserProbe.java <<'EOF'
import com.sun.enterprise.universal.xml.MiniXmlParser;
import java.io.File;
public class ParserProbe {
    public static void main(String[] a) {
        try {
            new MiniXmlParser(new File(a[0]), a.length > 1 ? a[1] : "bench");
            System.out.println("PARSE OK");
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
javac -cp "$CU_JAR" -d /tmp /tmp/ParserProbe.java 2>&1 | head -2
java -cp "/tmp:$CU_JAR" ParserProbe "$DX" 2>&1 | head -14
