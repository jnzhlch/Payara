package com.sun.enterprise.glassfish.bootstrap.osgi;

import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Properties;

/**
 * bug A 离线取证（PLAN.md「遗留 bug A」）：复刻 FeatureProvisioner.findInstalled
 * 修复前（模糊匹配 endsWith）与修复后（双向 URI 规范化精确相等）两个版本，
 * 对指定特性清单的 bundle 在「启动期 auto.install 清单」上逐个判定，
 * 打印两版差异与误判样本（哪个 location 被 endsWith 误中）。
 *
 * 用法（需要 FeatureResolver 同包访问，编译进本目录）：
 *   javac -cp [本地仓库 nucleus/core/bootstrap jar] -d . Probe3.java
 *   java -cp .;[同上] com.sun.enterprise.glassfish.bootstrap.osgi.Probe3
 *     [install级osgi.properties] [域级osgi.properties,可不存在]
 *     [installRoot] [instanceRoot] [特性清单.properties] [覆盖声明,逗号分隔,可省]
 *
 * 覆盖声明参数用于复现历史现场（如 bug A 现场的 admin-rest,jpa,web 三特性——
 * 域配置现状可能是实验后写回的五特性, 直接跑会失真）。
 *
 * 预期（m1-census 域, 声明 admin-rest+jpa+web）：
 *   auto.install 230 个；ejb-lite 16 jar 中 13 判已装、3 判未装；
 *   旧版若把 concurro/jakartaee-kernel/stats77 判「已装」即复现 bug A，输出误中样本。
 */
public class Probe3 {

    public static void main(String[] a) throws Exception {
        Properties props = new Properties();
        try (InputStream in = new FileInputStream(a[0])) { props.load(in); }
        File domProps = new File(a[1]);
        if (domProps.isFile()) {
            try (InputStream in = new FileInputStream(domProps)) { props.load(in); }
        }
        props.setProperty(com.sun.enterprise.glassfish.bootstrap.Constants.INSTALL_ROOT_URI_PROP_NAME,
                new File(a[2]).toURI().toString());
        props.setProperty(com.sun.enterprise.glassfish.bootstrap.Constants.INSTANCE_ROOT_URI_PROP_NAME,
                new File(a[3]).toURI().toString());
        if (a.length > 5) {
            // 复现历史现场: 声明三通道全部归一为指定特性集
            // 通道1/2: props 键 (install+域级 osgi.properties) —— 清掉再注入
            List<String> toRemove = new ArrayList<>();
            for (String k : props.stringPropertyNames()) {
                if (k.startsWith("payara.feature.")) {
                    toRemove.add(k);
                }
            }
            for (String k : toRemove) {
                props.remove(k);
            }
            // 通道3: domain.xml 的 feature-manager 元素 —— 影子 config 目录, 副本剔除该元素
            File shadow = new File(System.getProperty("java.io.tmpdir"), "probe3-shadow");
            File shadowCfg = new File(shadow, "config");
            shadowCfg.mkdirs();
            File domXml = new File(new File(a[3]), "config/domain.xml");
            try (java.io.BufferedReader r = new java.io.BufferedReader(new java.io.InputStreamReader(new java.io.FileInputStream(domXml), "UTF-8"));
                 java.io.PrintWriter w = new java.io.PrintWriter(new java.io.OutputStreamWriter(new java.io.FileOutputStream(new File(shadowCfg, "domain.xml")), "UTF-8"))) {
                String line;
                while ((line = r.readLine()) != null) {
                    if (!line.contains("<feature-manager")) {
                        w.println(line);
                    }
                }
            }
            props.setProperty(com.sun.enterprise.glassfish.bootstrap.Constants.INSTANCE_ROOT_URI_PROP_NAME,
                    shadow.toURI().toString());
            for (String f : a[5].split(",")) {
                f = f.trim();
                if (!f.isEmpty()) {
                    props.setProperty("payara.feature." + f, "true");
                }
            }
            System.out.println("声明覆盖: " + a[5] + " (清 props 声明 " + toRemove.size() + " 条; featureManager 经影子目录屏蔽)");
        }
        FeatureResolver.applyTo(props);

        String installList = props.getProperty(com.sun.enterprise.glassfish.bootstrap.osgi.Constants.AUTO_INSTALL_PROP);
        if (installList == null) {
            System.out.println("auto.install 未改写（无声明?）——需在声明了特性的域上取证");
            return;
        }
        List<String> locations = new ArrayList<>(Arrays.asList(installList.split("\\s+")));
        System.out.println("启动期 auto.install bundle 数=" + locations.size());

        Properties mf = new Properties();
        try (InputStream in = new FileInputStream(a[4])) { mf.load(in); }
        File installDir = new File(a[2]);
        int oldHit = 0, newHit = 0, mismatch = 0;
        for (String jar : mf.getProperty("feature.bundles").split(",")) {
            jar = jar.trim();
            if (jar.isEmpty()) {
                continue;
            }
            File f = new File(installDir, "modules/" + jar);
            if (!f.isFile()) {
                f = new File(installDir, "modules/autostart/" + jar);
            }
            String path = f.getAbsolutePath();
            String oldVerdict = oldFind(locations, path);
            String newVerdict = newFind(locations, path);
            if (oldVerdict != null) {
                oldHit++;
            }
            if (newVerdict != null) {
                newHit++;
            }
            boolean agree = (oldVerdict == null) == (newVerdict == null);
            if (!agree) {
                mismatch++;
            }
            System.out.printf("%-40s old=%-4s new=%-4s %s%n", jar,
                    oldVerdict == null ? "未装" : "已装",
                    newVerdict == null ? "未装" : "已装",
                    agree ? "" : "!! 分歧: 旧版误中=" + oldVerdict);
        }
        System.out.println("汇总: 旧版已装判=" + oldHit + " 新版已装判=" + newHit
                + " 分歧=" + mismatch + " (分歧>0 即 bug A 复现; 修复后 delta 应=分歧数+新版未装判数)");
    }

    /** 修复前实现（模糊匹配）——照抄 FeatureProvisioner 修改前原文 */
    static String oldFind(List<String> locations, String pathOrUri) {
        String want = toUri(pathOrUri);
        for (String loc : locations) {
            if (want.equals(loc)) {
                return loc;
            }
        }
        for (String loc : locations) {
            if (loc.endsWith(want) || want.equals("file:/" + loc.replace('\\', '/'))) {
                return loc;
            }
        }
        return null;
    }

    /** 修复后实现（双向规范化精确相等） */
    static String newFind(List<String> locations, String pathOrUri) {
        String want = toUri(pathOrUri);
        for (String loc : locations) {
            if (want.equals(toUri(loc))) {
                return loc;
            }
        }
        return null;
    }

    static String toUri(String p) {
        if (p.startsWith("file:")) {
            return p;
        }
        return new File(p).toURI().toString();
    }
}
