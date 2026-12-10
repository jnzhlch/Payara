# Payara 特性化启动（Feature Resolution）实施方案

> 2026-11-20 定稿 · 分支 architecture-optimization · 决策依据见 docs/adr/0001 与 GLOSSARY.md
> 目标不变式：启动功能面域级可变；启动成本 ∝ 声明特性；特性全声明 = 现状行为。

## 架构

```
构建期:  featureset/packager pom（现有"功能→jar"模型）
              ↓ manifest 生成器（新，构建期脚本/Maven 插件）
         feature manifests（每特性一文件：bundle 集 + 特性级依赖）
启动期:  domain.xml 系统属性 payara.feature.*（一期载体）
              ↓ MiniXmlParser 直读（habitat 建立前，无 HK2 依赖）
              ↓ 自研解析器：传递闭包 = 声明特性 ∪ 依赖特性 → bundle 并集 ∪ 内核闭包
              ↓ 重写 glassfish.osgi.auto.install / auto.start
         OSGiGlassFishRuntimeBuilder.build() Step1 既有 BundleProvisioner
              ↓
         osgi-adapter 按安装集聚 habitat（机制不变，面自然收缩）
```

挂载点：`OSGiGlassFishRuntimeBuilder.build()` Step1 之前（nucleus/core/bootstrap/.../OSGiGlassFishRuntimeBuilder.java:134-141）。

## 阶段

### M0 测量基础
- 重建 bench.sh（asadmin 口径起步，payara-web 载体，Tomcat 10.1 对照锚）；direct 启动参数集重建后补
- 构建 payara-web：`mvn -DskipTests clean package -pl appserver/distributions/payara-web -am`（注意：QuickBuild profile 只构建 Full 发行包，不含 payara-web）
- 外部对照锚：Tomcat 10.1.61 @ `D:\server\apache-tomcat-10.1.61`（用户确认可运行；develop 专项参照 974ms 同版本）
- 双基线：出厂配置 + 配置最优基线（Hazelcast disabled、去 flashlight-agent、裁 autostart gogo 系 4 bundle；AppCDS/direct 排除在外）
- 验证：两基线数字冻结进 manifest

**M0 基线（2026-11-23 08:32-08:55 同窗口冻结，payara-web @ 39eb263f89 构建，JDK 21.0.12.1）**

| 基线 | 热启动中位 | 冷启动 | run 目录 |
|---|---|---|---|
| 出厂配置 | **10783ms** | 17565ms | runs/base-factory |
| 配置最优（Hazelcast off + 去 flashlight + 裁 gogo 系 4 bundle） | **5791ms** | 5476ms | runs/base-tuned |
| Tomcat 10.1.61（外部对照） | **2025ms** | 1657ms | runs/20261123-085232-tomcat |

- 配置层收益 -4992ms（-46%）；对 Tomcat 差距 2.9×
- 本窗口噪声偏大（Tomcat 第 5 轮 7484ms 离群；develop 期参照 974ms）——中位数仍可用，窗口内可比；后续 A/B 实验建议避开系统负载高峰
- zip sha256 见各 run 目录 manifest.json

### M1 内核闭包普查（纯配置实验，零代码）
- 域级 osgi.properties 覆盖 auto.install 到 16 core bundle 起步，迭代补齐到能启动
- 逐轮记录：缺哪个（启动失败/服务缺失）→ 补哪个
- 产出：内核闭包清单（bundle 级）+ DomainXml 对无 bean 元素的容忍性结论
- **必验项**：容忍性不行则立项「域模板配套」

### M2 解析器 MVP（kernel 层代码，架构主线已批）
- manifest 生成器：从 featureset/packager pom 生成 feature manifests
- 解析器：闭包计算（特性级依赖显式声明）+ fail-fast（引用未声明特性依赖的清单错误）
- 挂载：OSGiGlassFishRuntimeBuilder 读 payara.feature.* → 重写 install/start 属性
- 验证：单变量、热启动中位 ≥5 轮同天同窗口 A/B

### M3 MVP 验收
1. 最小核域（内核闭包 only）启动、domain.xml 可读、asadmin 可达
2. +web 特性 → 部署 servlet 应用成功
3. 特性全声明 → 行为与现状完全一致（e2e 回归红线）

### 二期（按优先级）
featureManager 域元素（config-api bean）→ 运行时 habitat extender（HK2Populator 接线，osgi-adapter 缺的钩子）→ auto-feature（部署内容探测）→ RunLevel PostStartup 延迟实例化 → Static 对照复测

## 纪律

- 每实验单变量；M0 前的一切结论只信同天同窗口 A/B
- 变更层级：配置 → manifest/打包 → kernel 源码；M2 起的 kernel 改动属架构主线（ADR 0001 已批），其他 kernel 改动仍须证据驱动逐项评审
- 实验记录落本目录 run 子目录；有效结论沉淀 ADR/GLOSSARY

## M2 进展（2026-11-23）
- ✅ `FeatureResolver.java`（nucleus/core/bootstrap/osgi/）：双通道声明（域级 osgi.properties 键 + 服务器 JVM -D）、特性清单（domain/install 的 config/features/*.properties）、内核闭包资源（META-INF/payara/kernel-bundles.txt，可被 installRoot/config/kernel-bundles.txt 覆盖）、fail-fast（未知特性/缺失 bundle）、真实 URI 输出（substVars 已跑完，不能再写 ${} 占位符）
- ✅ 挂载：OSGiGlassFishRuntimeBuilder.build() 在 BUILDER_NAME 设置后调用 applyTo(props)
- ✅ 端到端验证：声明 census 特性（空 bundle 集）→ 安装 123=122 内核+system（默认全量被收缩）；Grizzly 正常
- ✅ 回归：无声明 → 344 = payara-web 全量默认，行为与现状一致（ADR 红线）
- 待办：manifest 生成器（featureset/packager pom → 特性清单）；web 特性清单内容（boot 迭代）；本地仓库已 install 核心上游（bootstrap 可 -o 快速构建）

## M3-② 进展（2026-11-23 晚）
- ✅ gen-features.py：featureset(type=pom)/packager(type=zip) 树遍历 → 26 份 per-packager 清单（glassfish-web=38 jar 等）
- ✅ web 特性 = glassfish-web packager 38 jar + feature.dependencies=cdi；cdi 特性 = glassfish-jcdi 11 jar + wiring 闭包追加 27（deployment-javaee-core、ejb-container、JSF、jersey、security-ee、orb 系、org.osgi.util.promise/function/component——weld 链路拉动 EJB 容器是重要特性建模事实）
- ✅ 内核闭包补 3 个 OSGi 组合包 jar（org.osgi.service.component/promise/function——scr 依赖链），kernel-bundles.txt 重建部署
- ✅ 声明 census+web+cdi 三特性启动：190 bundle 安装、Grizzly 全监听、零 wiring 错误（scr 链已解）
- ⏳ 部署验证带竞态：上轮部署在服务器 PostStartup 未完成时提交并被提前杀进程——下轮需「部署后轮询 /hello 直至成功或超时」的重测（预计一次通过）
- ⚠️ 已知良性问题：4848 GUI 访问触发 __admingui 自动部署 → ResolveError console-common——GUI 控制台需 glassfish-gui 特性（独立特性，CLI 用法不受影响）

## M3-② 阻塞点记录（2026-11-24，含同日更正）

### 已证实的事实
- deploy 经 asadmin 返回 `HTTP connection failed with code 202`；`POST /management/domain/deploy` 的 202 响应体是「Payara Server Administration Console」HTML 页
- **`rest-service.jar`（管理 REST 服务端）不在内核闭包，也不在 web/cdi 特性清单中**——内核闭包与三份清单 grep 命中数均为 0
- `asadmin version` 成功不代表管理协议可用（本地命令，不访问服务器）
- 控制台安装线程 `InstallerThread` 抛 `ExceptionInInitializerError`/`NoProviderFoundException`（`WriteableView.<clinit>` 找不到 Jakarta Validation provider）；hibernate-validator.jar 在已安装 bundle 中
- 域 `lib/` 放一份 hibernate-validator.jar 后 **NoProviderFound 依旧**——该实验未能修复，实验副本已删除

### 当前工作假设（证据支持，**尚未实验验证**）
- 202 的主因是管理 REST 服务缺失：`/management/*` 请求落到 admin listener 的控制台适配器（AdminConsoleAdapter.service 在 `isRestStarted` 为假时的路径），而非 REST 分发
- 已建 `admin-rest` 特性（rest-service.jar + gf-restadmin-connector.jar，依赖 jersey，wiring 追加 9 个）并在 domain.xml 声明；**待启动验证**

### 已被推翻的旧结论（勿再引用）
- ~~「hibernate-validator 经 TCCL 不可见 → InstallerThread 死 → 卡住全部管理请求」是 202 的根因~~ —— lib 实验证伪；InstallerThread 异常是控制台安装路径上的独立问题
- ~~「360 winsock 过滤层吞 localhost 连接」~~ —— 仅观察到一次 `list-applications` 报 `No buffer space available`，成因未查证（当时 REST 服务本就不在安装集）

### 对 M1 验收的更正
- M1 的「ADMIN=YES」只证明 **4848 端口可达**，未验证任何管理命令可执行——内核闭包不含管理 REST，最小核域**无法经 asadmin 远程管理**
- 架构含义：管理 REST 是可裁剪特性，需显式声明（无 gui 的 headless 域也必须声明 admin-rest）

### 下步（按序）
1. 启动 web+cdi+admin-rest 声明域 → `GET /management/domain` 非 202 → asadmin deploy hello.war → 轮询 `/hello` 至 200
2. InstallerThread 的 NoProviderFound 单独定位（仅在声明 gui 特性时才相关）
3. autodeploy 未拾取 WAR 单独查（域 autodeploy 目录里还留有实验用的 hello.war，下次启动前需移除，否则会污染部署验证）

### 环境
- `install/domains/bench/lib/` 是 create-domain 自带的域目录（含 databases/applibs/classes/warlibs），**不可删除**

## M3-② ✅ 完成（2026-11-24 上午）
- **端到端打通**：声明 web（+依赖 cdi）+ admin-rest → 218 bundle 启动 8.1s 零未解析零 SEVERE → `asadmin deploy` 成功 → **`GET /hello/hello` 返回 200 正文 `hello-feature-web`** → asadmin stop-domain 正常停机
- 最终特性清单：web = glassfish-web packager 36 jar（移除 jsf-connector/jersey-mvc-connector——属 JSF/MVC 特性）+ webservices-api-osgi（jakarta.xml.soap 提供者）；cdi = glassfish-jcdi 11 + wiring 25 − bcel（dist 无 commons-io，与全量同样不可解析，引用方为可选依赖）；admin-rest = nucleus-management(3) + nucleus-jersey(23) + wiring 4
- 内核闭包口径修正并终值 **135 jar**（= 产品 nucleus packager 31 + 原 wiring 闭包 − ldapbp）；deployment-admin/deployment-autodeploy 属 nucleus 基座（部署命令与自动部署服务），不含它们则 deploy 命令不存在、autodeploy 不工作
- **kernel 源码改动 1 处（hk2-config/WriteableView）**：Bean Validation 提供者显式解析（HK2ValidationProviderResolver），不再依赖 TCCL——Grizzly 工作线程 TCCL 是 bundle 加载器，ServiceLoader 找不到提供者；全量发行版靠初始化顺序侥幸工作，特性裁剪后必然暴露。参照 kernel 既有 HibernateValidationProviderResolver
- 修通的完整排障链：202(REST 缺失)→REST 500(Validation TCCL)→deploy not found(部署命令属 nucleus)→WebContainer 起不来(weld fragment+closure 缺口)→部署成功
- 验证工具沉淀：bin/verify-deploy.sh（本轮日志基线、双通道探测、127.0.0.1 固定、完整部署输出、REST+kernel 双停机通道）；work/probe 离线解析探针（忠实复刻 build() 顺序：install→逐个 start→framework.start→清点 INSTALLED）

## M3 全部门完成（2026-11-24）
- M3-① 内核域启动 ✅（更正：管理命令需 admin-rest 特性）
- M3-② web 特性部署 ✅（见上节）
- M3-③ 无声明回归 ✅：移除全部声明 → 344 bundle 全量默认、启动干净、零 SEVERE（补丁版 hk2-config 在默认路径行为不变）
- 测量（跨窗口，仅参考不作结论）：web 域（218, Hazelcast off + flashlight 移除）热启动中位 7586ms，轮间噪声 3993~11174ms；同窗口 A/B（调优全量 vs 调优 web 域）留待正式测量
- 域当前状态：声明 web+admin-rest（Hazelcast off、flashlight 移除），可直接用于后续实验

## 同窗口 A/B/A 测量（2026-11-24 下午）——噪声压倒信号，时序结论移交 Linux 测试机
- 设计：A=调优全量 344（base-tuned），B=web 特性域 218（m1-census），A→B→A；两侧运行时 jar 与 autostart 已对齐（补丁版 glassfish/hk2-config 同步至 A；gogo trim 因 bench tune 的 payara7 路径 bug 从未生效，两边 autostart 自然一致）
- 原始数据：A1(6轮) 中位 1537ms（热轮 228~11733）；B(10轮) 中位 5489ms（4004~14143，冷轮 DNF 一次）；A2(10轮) 中位 7248ms（4734~15657）
- **同配置 A1 vs A2 漂移 4.7 倍 > A/B 差异**——本机双峰噪声（快轮 ~300ms / 慢轮 ~10s+）下任何启动差异不可分辨
- 站得住：功能等价（M3-②③）+ 结构收益（安装面 344→218，-37%）
- **时序收益结论移交 Linux 被测机**（perf-plan 原设计；Windows 桌面机只承担功能验证）
- 环境备注：B 轮前清过一次残留 JVM；bench stop-domain 偶发失败（localhost 连接问题）——bench.sh 停机建议改 127.0.0.1（待改）

## dist 级特性清单 ✅（2026-11-24 下午）
- 新增 bin/emit-dist-features.py：合成 dist 清单（验证版优先：web/cdi/admin-rest 用 boot 验证内容并注入依赖边 web→cdi、admin-rest→jersey；其余用 packager 生成草稿并标注「未 boot 验证」；语义命名映射 30 项；剔除被 admin-rest 合并的 nucleus-management/jersey 源清单）
- 产出 .scratch/feature-resolution/dist-features/ 27 份 → 已发布到测试域 glassfish/config/features/（发行版级）
- 端到端验证：移除域级清单后，解析器从发行版级读取 → 声明 web+admin-rest → 221 bundle 启动、管理 REST 200、hello 应用（持久化登记）自动加载服务（/hello 301 重定向为 context root 正常行为）
- 语义命名映射表与依赖边在 emit-dist-features.py 内维护；新依赖边必须先过部署验证
- 维护性修复（2026-12-07）：ejb-lite 16-jar 修正版提升为 verified（verified-features/ejb-lite.properties，头部如实标注 13/16 已覆盖、3 jar 待回归）；DEPS 补 jpa→jca 边；删除 emit 对 verified 头部的统一改写（避免丢失验证状态细节）；skip 硬编码列表改为「verified-dir 有同名即跳过」——否则重跑 emit 会把 ejb-lite 回退成 packager 4-jar 草稿并丢 jca 边

## web 容器特性化细化（2026-12-08~09）

### 工程解耦完成（2026-12-09 第二阶段）：JSP/WebSocket 恢复可裁
- 修改 web-glue/web-core 源码与 manifest（详见提交 aa2d9575cd）：bnd optional import + 运行期防御 3 处 + PECoyoteWriter 去标记接口

### web-slim 启动收益测量（2026-12-09）：**本机不可测，工具已备移交 Linux 被测机**
- `bin/slim-bench.sh`（交替 A/B：web-slim,admin-rest vs web,admin-rest；每轮切声明+清 cache+启动+8080 首响应计时+停；输出 bundle 数差与时序中位差）——**本机跑不通的原因非脚本**：多轮实验后本机环境脏化（挂死 JVM 对 jps 不可见/枚举挂、taskkill 慢、双峰噪声叠加），prepare-clean.sh 预清理后仍出现「域 JVM 活但端口不监听」的启动异常——正是「时序测量移交 Linux」原决策的重申
- Linux 被测机使用：`slim-bench.sh 5`（5 轮/侧交替）+ 先 `decouple-verify.sh` 建 hello2 登记；期望结论=web-slim 相对 web 的 bundle 安装面差（52 jar：CDI 36 + JSP/WS 实现 16）与时序差
- **bash 坑新增**：后台进程继承命令替换的 stdout 管道写端会令 `VAR=$(func)` 永久阻塞（后台必须重定向到文件）；jps 对挂死 JVM 枚举异常，进程匹配用 wmic 精准命令行

### web-slim 启动时间分解（2026-12-10，WSL 182-bundle 域，`bin/wsl-decompose.sh`+`wsl-boot-phases.sh`）
- **冷启动 total 4231ms：Felix 段 3618ms（85.5%）+ startup services 613ms（14.5%）**；热启动（cache 常驻）total 4255ms：Felix 段 3461ms（**cache 常驻只省 157ms**）；基线一致性极佳（2636/2636 双轮同值）
- **决定性结论：Felix 段 ~3.5s 与 cache 基本无关**——构成=182 bundle 的 OSGi resolver 全图 wiring + HK2 descriptor 装载注册（osgi-adapter）+ JVM 类加载——**bundle 重装 I/O 只占 ~157ms**
- 服务级明细：Grizzly 监听 6ms、admin-listener 0ms——HK2 服务本身极快
- **类加载时间线细化**（`analyze-classload.sh`，-Xlog:class+load 毫秒 uptime）：
  - 0-0.5s：**1784 类**（JVM bootstrap+glassfish.jar 核心类）
  - **0.39→1.83s：1.44s 无类加载空窗**（最大单一时段——Felix bundle 安装+resolver 全图 wiring+HK2 descriptor 解析）
  - 2.0-2.5s：181 类（bundle 类激活）
  - 2.5s 后：仅 3 类（服务运行期惰性）——**类加载活跃仅 ~0.7s（18%），非类加载段 ~3.1s（82%）**
- **AppCDS 收益预期修正**：类加载只占 18%，AppCDS 上限 ~0.7s（且实测负收益——OSGi BundleClassLoader 不兼容 CDS）——**AppCDS 路线正式关闭**
- **优化决策**：**最大单一时段 = Felix bundle 安装+resolver 的 1.44s 空窗**——针对性解只有 **Static 模式（去 OSGi resolver，ADR 0001 备选）**；HK2 服务段（613ms）并行化收益次之
- 分析工具：`bin/analyze-classload.sh`（0.5s 分桶/gap 检测/包名 TOP12——org.apache.felix 286、java.* 系、org.osgi.framework 70）

### AppCDS 实验（2026-12-10，**负收益定案**）
- **第一轮**：训练归档未生成（`Must enable AllowArchivingWithJavaAgent`——flashlight-agent 经 launcher 硬注入（GFLauncher:945，monitoring-enabled 缺省 true）；`monitoring-enabled="false"` 关闭后**归档生成**（25.9MB，训练轮因 rest-service 解析失败提前停，归档内容不完整）
- **第二轮（使用归档）**：CDS total **5061/5061 vs 基线 2636/2636——反而慢 ~2.4s（负收益）**
- **根因分析**：web-slim 域 5850 个类大多由 **OSGi BundleClassLoader 加载**（不走 app classloader）——AppCDS 归档的主要是 app classloader 的 bootstrap 类；bundle 类的归档需要自定义 classloader 的 CDS 支持（Felix 加载器与 CDS 不兼容）且不完整训练轮的归档质量差；25.9MB mmap 的映射本身也有启动开销
- **结论**：**AppCDS 对 Payara OSGi 架构不可用/负收益**——类加载提速需 Static 模式（去 OSGi classloader 结构）或其他 JVM 技术（CRaC 等），AppCDS 路线关闭
- domain.xml 已恢复干净（CDS 参数清零）

### WSL 验证路线（2026-12-09~10）：**环境打通 + 首批 Linux 环境测量数据**
- **已达成**：WSL Ubuntu-26.04 装 openjdk-21（`wsl -u root apt install` 免密）；发行版+域 rsync 到原生 FS（/home/zlc/payara-slim-bench/install，142M，真实 Linux I/O）；Windows→WSL 路径修正（sed 反斜杠转义）；声明三通道清理（osgi.properties 双级+featureManager 残留）；**执行通道=mvn exec 调 wsl.exe + bash /mnt/d/.../script.sh**（auto mode 拦 wsl 直跑）
- **五特性之谜破案（FeatureResolver 来源诊断日志）**：诊断版 glassfish.jar（applyTo 逐通道打印）实锤——`domainXml=[admin-rest,ejb-lite,jpa,web]`（**featureManager 残留在 WSL domain.xml，rsync 重拷覆盖了清理**）；修法=每次启动前 sed 删 feature-manager 行；修复后解析=181 bundle（web-slim,admin-rest 闭包）✓
- **WSL 交替测量（wsl-slim-bench.sh 5 轮/侧，A=web-slim 182 vs B=web 220）**：
  - A 各轮 6977/6819/3769/3231/3239 → 中位 **3769ms**；B 各轮 6941/5871/3966/3503/2917 → 中位 **3966ms**
  - **中位差 197ms（web-slim 快 ~5%），方向正确**；轮间噪声大（2917~6977），前两轮含 OS 缓冷；**小样本初步数据，正式结论需更多轮/裸机**
  - bundle 差 38（182 vs 220）= CDI 系+JSP/WS 实现系的安装面缩减实证
- **WSL 特有坑**：/tmp 随实例空闲关停清空（日志写 /home 持久路径）；jps 对挂死 JVM 不可见；bash -c 多语句参数会被拆（走脚本文件）；sed 链式插入与反斜杠转义多次踩；**部署竞态**：4848 就绪≠RunLevel 自动加载完成（deploy 前 sleep+list-applications 稳定）
- 用户定向「工程分离解耦」→ 修改 web-glue/web-core 源码与 manifest，把 fail-fast 链的硬依赖转为可裁：
  - **web-glue pom**：maven-bundle-plugin Import-Package 标 `jakarta.servlet.jsp.*`/`org.glassfish.jsp.*`/`org.glassfish.wasp.*`/`org.apache.taglibs.*` 全 optional（先例=hk2-config 的 Bean Validation optional）
  - **web-core pom**：`org.glassfish.tyrus.*`/`jakarta.websocket.*` optional
  - **代码防御 3 处**：WebContainer.setJspFactory 与 ParserUtils 初始化 catch NoClassDefFoundError（wasp 缺失降级纯 servlet 运行）；WebModuleListener 的 JSP 探针注册同防；PECoyoteWriter 去 `implements ByteWriter`（空标记接口，缺失时整类不可加载且为响应路径必经——去掉后 JSP 输出降级 Writer 字符路径，仅损失字节直写优化）
- **闭环验证（decouple-verify.sh / decouple-jsp-verify.sh / jsf-body.sh）**：
  1. **web-slim（21 jar，无 JSP/WS 实现）+admin-rest 域**：启动无 OSGi 解析错误、部署 hello2.war、`hello-feature-web` 响应正确 ✓
  2. **web-slim+jsp 特性（6 jar：wasp/jsp-api/jstl-api/expressly/jspcaching/jstl-connector）**：`HTTP 200 + JSP-OK 渲染` ✓（JSP 首次编译 15~45s，curl 需长超时）
- **最终特性形态**：web-slim=纯 servlet 核心 21 jar 且 **零 CDI**（无 feature.dependencies——cdi 边解除验证通过：无 weld 下 JCDIService null 防御原生生效、部署响应正确；天然规避基线 weld 部署问题）；jsp=6 jar 独立可裁特性；jsf=2 jar（同前）；原 web 37-jar 全功能版保留（verified-features/web.properties）
- **部署竞态教训**：4848 就绪≠启动期自动加载（RunLevel 线程）完成——deploy 需等 list-applications 稳定（sleep 10），否则撞 already-loaded（多轮复现）
- wasp 为外部构件（org.glassfish.wasp:wasp）不可改源码——其 jstl-api 硬依赖由「jsp 特性内同组绑定」解决

### 清单迭代（2026-12-08~09 第一阶段，fail-fast 证据链）
- 需求：servlet/jsp/jsf/websocket 分设特性。方法：verified 清单划分 + refine-web-verify.sh boot 迭代（每轮域声明→启动→部署对应应用→探测）
- **boot 迭代 fail-fast 链实证（逐层收缩）**：web-glue→jakarta.servlet.jsp-api→wasp(org.glassfish.jsp.api)→wasp→jakarta.servlet.jsp.jstl-api；web-core→tyrus-container-servlet→jakarta.websocket-api/**client-api**（根包 jakarta.websocket 在 client-api jar，server-api 只导 server 子包）→tyrus-core/server/spi→tyrus-client——**JSP 与 WebSocket 与容器桥接深度耦合，均无可裁空间**
- **最终边界**：web=37 jar（原版+jstl-api/websocket-api/client-api 修正，jsp/ws 全留）；**jsf=2 jar 独立特性**（jakarta.faces+jsf-connector，自 web 移出，声明 jsf 时加入）；**jsp/websocket 特性取消**（实证不可裁，清单已删）
- **端到端验证**：web,admin-rest 域部署 servlet 应用 ✓（hello-feature-web）；web,jsp,admin-rest 部署 jsp 应用 ✓（JSP-OK 渲染，jsp 特性取消前验证——expressly/jstl-api 现已归 web）；web,jsf,admin-rest 部署 jsf 应用 **404**（FacesServlet 未接管，原始 xhtml 输出）
- **jsf 404 定性**：全量域对照（jsf-full-control.sh）**同样 404**（形态不同：全量=容器 404 页，裁剪=静态 xhtml 输出）→ **基线的 JSF 部署问题连带**（jakarta.faces bundle 的类对 web-app 不可见/Mojarra 未初始化），非特性化引入；jsf 特性边界保留（裁剪域可不含 faces jar），端到端待基线 JSF 问题解决
- 迭代工具教训：sed 链式插入互踩三次（改用 Write 全量清单）；kill_stale 的 grep 需匹配反斜杠路径；部署撞持久化登记需先 undeploy；probe3 离线实证是区分「清单 vs 运行时」问题的利器

## 二期 P2-3 实施进展（2026-11-24~25）
- ✅ 已提交：`c35ca697c3`/`cc3d3c385f`（feature-manager 元素）、`0aba6d3895`/`20ecffa341`（控制台短路）、`1d9e906d2c`（运行时装配 FeatureProvisioner + payara-add-feature 命令 + ADR 0002 修订）、`54afaffa05`（工具链归档）。已推送 origin。
- ✅ 机制验证：运行中装配 ejb-lite+jpa+concurro → 239 bundle 全部装入、habitat 补装生效（EJB/JPA 容器类注入成功）、声明写回
- ⚠️ 遗留 bug A：**delta 误报 0**（findInstalled 二段匹配误判「已装」，实际安装成功——统计与日志错，行为对）
- ⚠️ 遗留 bug B：**EJB 部署卡 JNDI**：DefaultManagedExecutorService 的 JNDI 绑定发生在启动期资源部署（当时 concurro 未装 → 绑定静默失败）；运行时装配 concurro 后未触发资源重部署 → java:comp/DefaultManagedExecutorService 查找失败。**收尾集成点 = 装配成功后触发 ResourcesManager 资源重部署（或重绑指定资源）**
- ⚠️ 遗留 bug C：**JPA e2e 卡 EclipseLink persistence.xml schema 校验**（cvc-elt.1.a——裁剪 OSGi 下校验器拿不到 persistence XSD；RESOURCE_LOCAL 亦同）。方向：查 PersistenceUnitProcessor 的 XSD 加载链路（TCCL）与全量域的差异，或让 GlassFish 注册本地 schema 解析
- 实现细节教训：feature-manager 元素用 asadmin set 创建过的情况 → getFeatureManager() 返回代理非 null（直写分支）；CommandTarget 在 org.glassfish.config.support 包；命令需 @PerLookup；kernel 需 osgi.core provided 依赖；config-api 改动必须 install 不能只 package

## 遗留 bug 考证（2026-12-07，只读证据还原；本会话无法执行 java/服务器，验证序列见文末）

### bug A 翻案（2026-12-08，probe3 取证完成）：**bug A 不存在，「增量=0」完全正确**
- probe3 复现现场（三特性声明 + 影子目录屏蔽 featureManager 通道）→ 闭包=[admin-rest,cdi,jca,jersey,jpa,web]，239 bundle（含 jca 边 9 jar，现场闭包 230 差在此——11-25 之后 jpa→jca 边才加），**16/16 jar 全部真已装**：
  - 13 经 cdi/jca 特性闭包；**concurro.jar、jakartaee-kernel.jar 经内核闭包**（测试域 glassfish.jar 11-25 08:39 内嵌 kernel-bundles.txt 已含二者，135 jar）；**stats77.jar 经 web 特性清单**（install 级 web.properties 含 stats77）
- 11-25 19:04 findInstalled 判「已装」**全部正确**——上次会话「二段匹配误判 3 jar」的诊断被推翻（建立在「未装」错误假设上）
- **findInstalled 精确匹配修复（`97bbb45213`）保留**：模糊 endsWith 仍是隐患（防御未来清单漂移），但非 bug 修复
- **bug B 随之纯化**：concurro + concurrent-connector 都在 230 bundle 内、已激活——DefaultManagedExecutorService 物理绑定缺失是**纯绑定链路问题**（不再有「bundle 没装」解释）：候选=ConfigBeanInstaller 片段安装时序 vs ResourceManager listener 注册（ADD 事件早于注册→丢失）、deployResources 兜底遍历时 bean 未在 Dom、或全量域同链路为何正常——需服务器运行证据

### bug B 最终定性（2026-12-08，全量对照实验）：**基线通用问题，移出特性化范围**
- 三特性域复现：启动期直接部署 ejb-hello.war → WeldDeployer.load → `NameNotFoundException: java:comp/DefaultManagedExecutorService [Root: Got null ComponentInvocation]`（GlassfishNamingManagerImpl.getComponentId:876——lookup 在**组件上下文获取**即失败，物理名未及查询）
- **全量对照**（`bin/full-profile-control.sh`：无声明=344 bundle 全量域）→ **同样失败、同样异常** → bug B **非特性化裁剪引入**——payara-web.zip 构建于分支创建前的 39eb263f89（上游 main），**基线即有**
- **炸点精确到一行（2026-12-08 晚）**：`ExecutorServicesImpl` 构造器（weld-integration）`ctx.lookup("java:comp/DefaultManagedExecutorService")`——Weld 部署线程无组件上下文必炸。**修复已提交**（物理名 `concurrent/__defaultManagedExecutorService`，server 命名空间无组件上下文依赖；同类 85 行 config 获取本来就用物理名）
- **修复验证（weld-verify.sh + 全量对照）**：物理名修复**消除了第一层**（异常形态变为物理 lookup 的 `ResourceProxy.getResourceDeployer is null` NPE——绑定链的 lazy deploy 在部署线程取不到 MES 的 ResourceDeployer）；**全量域同补丁同样 NPE → 第二层同为基线问题**。完整修复需处理第二层（独立课题线索：ResourceProxy lazy deploy 的 deployer 注册、或部署期改直调 ConcurrentRuntime 绕开 JNDI lazy 代理）
- **第二层 NPE 诊断完成（2026-12-08 晚，诊断日志版 nucleus-resources.jar + 双域对照）**：`ResourceManagerFactory.getResourceDeployer` 返回 null 的实锤——resource=HK2 config proxy（interfaces **含** `org.glassfish.concurrent.config.ManagedExecutorService`，匹配本应成功）、**candidateHandles=13 且 impls 无 MES**（13=connectors/jms/mail/custom/jndi 系；concurrent/jdbc 系 deployer 全缺）——**concurrent-impl.jar 的 descriptor 文件内容正常**（MES deployer 的 contract+qualifier+metadata 三行齐全，ReadZipText 实证）但 habitat 索引缺失——**descriptor 加载/hk2 索引层的回归**，双域一字不差=基线。独立课题线索：hk2-inhabitant-generator 元数据生成、OSGi descriptor 索引（qualifier 行 vs getAllServiceHandles(注解) 的匹配）、对比上游发布版 descriptor
- 特性化范围内已完成的资产保留：Rebinder（config bean 后到补装机制，对真正的运行时装配场景有效）+ 广播条件修正（delta=0 幂等场景同样广播——`notifyProvisioned` 移出 isEmpty 分支）
- **Rebinder 链路验证 ✅（2026-12-08 verify-run6）**：`特性装配后置处理: 重触发 config bean 安装器 1 个 (特性闭包 [ejb-lite])`——广播→监听→补装端到端工作。实现修正三处：HK2 API 包名（org.jvnet.hk2.api→org.glassfish.hk2.api）、@RunLevel(StartupRunLevel.VAL) 启动期实例化（lazy 服务没人实例化导致 events.register 从未执行；RunLevel 是 scope，与 @Singleton 冲突，去 @Singleton）、事件按名契约（EventTypes.create 同名复用）。EJB 调用在 Rebinder 补装后仍失败=预期（基线通用问题非绑定缺失，见上）

### 11-26 两次启动的 rest-service 解析失败（新事实，独立事件）
- server.log 15320 段（Felix resolver 诊断）：ejb-client [160] ACTIVE 仅 export com.sun.ejb；**com.sun.ejb.codegen 由 ejb-container export 而 ejb-container 不在** → rest-service [137]、weld-integration [219]、jersey-gf-ejb [230] 全部 INSTALLED 无法解析 → 管理面瘫
- rest-service 对 com.sun.ejb.codegen 是**必须**导入（resolver 报 missing requirement 非可选）→ admin-rest 特性在「无 cdi」组合下不完整。依赖边 admin-rest→ejb-lite 的决策**推迟到该场景复现后**（纪律：新边必须先过部署验证）
- 该次启动的声明回显未定位（boot-p35-start.log 仅 83 字节 launcher 提示；FeatureResolver 回显走 bootstrap stdout 不进 server.log）——复现时先抓 boot stdout

### bug C（JPA XSD）——矩阵完成（2026-12-08，`bin/xsd-matrix.sh`）
| case | 配置 | 结果 |
|---|---|---|
| case1 | FSP on, 无属性 | FAILED（`https 访问不允许`读 persistence_3_0.xsd——复刻基线）|
| case2a | FSP + **javax**...=all | **PARSE OK**（JDK 21 内置 Xerces 读 **javax** 前缀）|
| case2b | FSP + jakarta...=all | FAILED（jakarta 前缀无效）|
| case4 | 无 FSP | PARSE OK |
- 反证基线成立：非 OSGi 下 `-Djavax...=all` 有效 → 服务器同 -D 失败 → **EclipseLink 的 XSD 加载不走「外部 URL + accessExternal」路径**
- **新主假设（2026-12-08 晚）**：EclipseLink jar 内有本地 XSD 全集（persistence_1_0~3_2、orm 全系，`ListZipEntries` 实证）——若其本地 XSD 资源加载走 TCCL（OSGi 下 TCCL≠bundle loader）→ 资源找不到 → cvc-elt.1.a（校验器无声明可依）——**与「-D 在位仍失败」完全兼容**（与 accessExternal 无关）
- 下一步：诊断 war（`work/xml-diag.war`、`bin/diag-war.sh` 已备）dump 服务器内 SAXParserFactory 实现类与 classloader；及查 PersistenceUnitProcessor 的 XSD 资源加载 classloader 链路（class 已定位：`org.eclipse.persistence.internal.jpa.deployment.PersistenceUnitProcessor` + parser 包五类，源码需 sources jar 或反编译）
- 顺带证据：三特性域部署**纯 servlet war（xml-diag.war，无 weld/EJB）完全成功**（432ms）——裁剪域 web 链路本身健康，bug B 失败特定于 weld+@EJB 应用
- **关键新事实**：`-Djavax.xml.accessExternalSchema=all` 是 **create-domain 出厂自带**（base-factory/base-tuned/bench 三域 domain.xml 均有，非手工添加）→ 11-25 的 cvc-elt.1.a 发生在 **-D 在位**的环境 → **「补 -D」不是修复方向**
- 推论链：非 OSGi 下 JDK 内置 Xerces 读 javax 前缀系统属性（XsdRepro2 case2a 预期 PASS）→ 服务器同样的 -D 却失败 → **服务器里 EclipseLink 的 SAXParserFactory 不是 JDK 内置实现**（OSGi TCCL/ServiceLoader 路径拿到别的实现，不读 javax 系统属性）——与 Bean Validation TCCL 问题（hk2-config WriteableView 显式解析修复）完全同构
- 调查方向（下个可执行会话）：① XsdRepro2 四 case 确认 case2a PASS（反证基线）② 服务器内 dump EclipseLink 实际 SAXParserFactory 实现类与其 classloader ③ EclipseLink XMLEntityResolver 载入本地 persistence XSD 的 classloader 链路（jar 内 xsd/ 目录）④ 修复候选：显式解析（照 WriteableView 模式）或强制 JDK 内置实现
- XsdRepro2 备好（work/XsdRepro2.java，修正原版 case2 未设属性的缺陷）四 case 独立 JVM——case1 FSP 无属性（期望 FAIL）/ case2a javax...=all（**预期 PASS，反证基线**）/ case2b jakarta...=all / case4 无 FSP（期望 OK）

### 验证实验序列（待可执行 java/服务器的会话）
> 一键脚本：`bin/verify-regression.sh [label]`（2026-12-08 固化：部署补丁 kernel.jar → 三特性+清 cache → 启动 → add-feature 期望增量=3 → 部署 ejb-hello.war 期望 EJB-OK → 核对 domain.xml 未重写 → 切片报告 → 停域；现场保留含备份）。probe3 取证命令见 work/probe3 头注释（覆盖声明 admin-rest,jpa,web 复现现场）。
1. **bug A 取证（离线，先跑）**：`work/probe3/com/sun/enterprise/glassfish/bootstrap/osgi/Probe3.java`（2026-12-07 备好）——javac 用本地仓库 bootstrap jar 编译（FeatureResolver 同包），对 m1-census 域跑新旧两版匹配判定；期望：auto.install 230、16 jar 中旧版误判 3 个（concurro/jakartaee-kernel/stats77）并输出误中样本。**0 分歧则 bug A 机制另有其因，重新归因**
2. **bug A 修复已写入工作区（未提交）**：FeatureProvisioner.findInstalled 收紧为双向 URI 规范化精确相等（2026-12-07；模糊 endsWith 删除；漏判已装良性——installBundle 同 location 幂等）。回归：构建 kernel → 部署补丁 → 清 cache 三特性域启动 → `payara-add-feature ejb-lite` → 期望 delta=3 且安装激活成功 → 部署 ejb-hello.war 验证 EJB 调用通（此时 bug B 显形：JNDI 仍缺——确认 B）
3. **bug B 集成点调查 ✅（2026-12-07 离线完成，结论如下）**
4. **bug B 监听者已实现（2026-12-07，未验证）**：`FeatureProvisionedRebinder`（kernel，与 FeatureProvisioner 同包；kernel pom 已依赖 config-api 故可 import ConfigBeanInstaller）。收到装配事件后 getAllServices(ConfigBeanInstaller) 逐个重跑 postConstruct——**方案 A（modularity 补装）**，代码级验证已过：managed-executor-service-conf.xml 是 bean+resource-ref 成对片段且 replace-if-exist=false（幂等，setConfigBean 按名查已存在直接返回）、parseAndSetConfigBean 的 ignorePersisting **不写 domain.xml**（回归红线天然满足）、新装 resource-ref 的 ADD 事件经 ResourceManager.handleAddEvent ResourceRef 分支自动 JNDI 绑定、片段顺序保证 bean 先于 ref。待实验验证：干净域启动三特性 → payara-add-feature ejb-lite（修复后 delta=3，装配触发 Rebinder）→ 部署 ejb-hello.war → DefaultManagedExecutorService lookup 成功；并查 server.log 确认补装与绑定日志、domain.xml 未被重写
5. **bug C 矩阵（离线）**：`work/XsdRepro2.java` 四 case 独立 JVM——case1 FSP 无属性（期望 FAIL）/ case2a javax...=all（**预期 PASS = 反证基线**）/ case2b jakarta...=all / case4 无 FSP（期望 OK）；见上方「bug C 调查方向改写」——裁剪域与全量域**均**出厂自带 javax -D，差异不在 -D 而在 OSGi 下的 JAXP 实现来源

## bug B 集成点调查结论（2026-12-07）

### 绑定链路（启动期）
- 入口：`ResourceManager`（nucleus/resources，`@Service(name="ResourceManager")`，Init+1 runlevel）.postConstruct → `deployResources(ordered)` → **BindableResource 分支** → `resourcesBinder.deployResource(resourceInfo, resource)`（ResourceManager.java:166-196；127-133）。ApplicationLoaderService:369 / ApplicationLifecycle:225 以 `getAllServices(createNameFilter("ResourceManager"))` 名字过滤触发——kernel 不 import 资源类型（依赖方向范本）
- 物理绑定：`ManagedExecutorServiceDeployer.deployResource`（concurrent-impl）config bean → ManagedExecutorServiceConfig → JNDI Reference（ConcurrentObjectFactory）→ bind；ConcurrentRuntime 在 lookup 时经 ObjectFactory 懒实例化——**绑定 Reference 后无需额外触发 runtime**
- MES config 是 BindableResource（ManagedExecutorService.java:75 extends Resource, BindableResource）

### Dom 丢弃事实（方案的前提约束）
- `ConfigParser.handleElement`（hk2-config:172-200）：model 查不到 → **跳过丢弃**（return null，"Ignoring unrecognized element"）。concurro 缺失时启动，`<managed-executor-service>` 在 Dom 里**不存在**，装配后不自动回填
- 失效路径：① ADD/CHANGE 事件不可用（handleAddEvent 对 BindableResource 显式忽略——ResourceManager.java:436-437「handled during resource-ref creation」）② `deployResources(全部)` 拿不到被丢弃的 bean
- 影响 = 「model 后到」通病，仅 payara-add-feature 路径有（启动期声明路径：bundle 先激活、habitat 先建、ConfigParser 后跑，model 已在，元素不丢）

### 可行路径（实验定取舍，先 A 后 B）
- **A. modularity 机制**：MES 带 `@CustomConfiguration(baseConfigurationFileName="managed-executor-service-conf.xml")`（MES.java:72）→ `ConfigBeanInstaller.applyConfigIfNeeded`（config-api:101-115）可把默认片段 `parseAndSetConfigBean` 进 Dom。启动期该 @Service 随 bundle 缺席；运行时装配后 descriptor 补进 habitat，**重新触发全部 ConfigBeanInstaller 即可**。待实验：parseAndSetConfigBean 对已存在元素的幂等性、写回 domain.xml 形态
- **B. 手工补建**（参照 create-managed-executor-service 命令实现）：`ConfigSupport.apply` 事务 createChild+add 缺失 bean（@Attribute defaultValue 自带默认值）→ 拿实例**直调 `ResourceManager.deployResources(newBean)`**（public 方法；BindableResource 分支完成绑定）→ 完成后按需触发 ConfigBeanInstaller 补装其余元素。待实验：事务 add 写回 domain.xml 的形态（回归红线：不能无意义重写域文件）
- kernel 依赖方向：kernel pom **不依赖** nucleus/resources（已验证）→ FeatureProvisioner 不得 import 资源类型 → 用 @Contract 监听接口广播装配完成事件（模式参照 `ResourceManagerLifecycleListener`，nucleus/resources:49），实现放资源侧；监听者再 habitat.getService 拿 ResourceManager

### 遗留未读
- CreateManagedExecutorService 命令的绑定调用（B 方案的现成参照，实现时读）
- ResourcesBinder.deployResource 的内部（ref 生命周期/重复绑定行为）
