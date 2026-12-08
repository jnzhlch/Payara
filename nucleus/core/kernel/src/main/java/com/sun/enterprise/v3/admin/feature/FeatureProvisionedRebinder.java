/*
 * Copyright (c) 2026 Payara Foundation and/or its affiliates.
 *
 * This program and the accompanying materials are made available under the
 * terms of the Eclipse Public License v2.0 which is available at
 * https://www.eclipse.org/legal/epl-2.0/.
 */

package com.sun.enterprise.v3.admin.feature;

import java.util.Set;
import java.util.logging.Level;
import java.util.logging.Logger;

import org.glassfish.api.StartupRunLevel;
import org.glassfish.api.event.EventListener;
import org.glassfish.api.event.EventTypes;
import org.glassfish.api.event.Events;
import org.glassfish.hk2.api.PostConstruct;
import org.glassfish.hk2.api.PreDestroy;
import org.glassfish.hk2.api.ServiceLocator;
import org.glassfish.hk2.runlevel.RunLevel;
import org.jvnet.hk2.annotations.Service;

import com.sun.enterprise.config.modularity.ConfigBeanInstaller;

import jakarta.inject.Inject;

/**
 * 运行时装配后的 config bean 补装 (bug B 收尾集成点, 见 PLAN.md 2026-12-07 调查结论)。
 *
 * <p>背景: 特性 bundle 在启动期缺席时, domain.xml 里对应的资源元素被 {@code ConfigParser}
 * 丢弃（model 未注册）——典型如 concurro 缺席时的 {@code <managed-executor-service>}。
 * 运行时 {@code payara-add-feature} 装入 bundle 后 habitat 补装了服务描述符, 但 Dom 树
 * 不会自动回填, 导致 JNDI 物理绑定缺失（{@code java:comp/DefaultManagedExecutorService}
 * lookup 失败）。
 *
 * <p>机制: 收到 {@link FeatureProvisioner#FEATURE_PROVISIONED_EVENT} 后重触发全部
 * {@link ConfigBeanInstaller}。modularity 机制按 {@code @CustomConfiguration} 默认片段
 * （如 concurrent-connector 的 managed-executor-service-conf.xml: bean + resource-ref
 * 成对）补装进 Dom——{@code replace-if-exist="false"} 幂等（已存在直接返回）,
 * ignorePersisting 不写 domain.xml；新装 resource-ref 的 ADD 事件经
 * ResourceManager.handleAddEvent 的 ResourceRef 分支自动完成 JNDI 绑定。
 *
 * <p>对已实例化的 installer 手动重跑 postConstruct 是幂等的；对装配后新进 habitat 的
 * installer, getAllServices 实例化时已跑过一次, 再调一次由幂等性兜底。
 */
@Service
@RunLevel(value = StartupRunLevel.VAL, mode = RunLevel.RUNLEVEL_MODE_NON_VALIDATING)
public class FeatureProvisionedRebinder implements EventListener, PostConstruct, PreDestroy {

    private static final Logger logger = Logger.getLogger(FeatureProvisionedRebinder.class.getPackage().getName());

    private static final EventTypes<Set> FEATURE_PROVISIONED =
            EventTypes.create(FeatureProvisioner.FEATURE_PROVISIONED_EVENT, Set.class);

    @Inject
    private Events events;

    @Inject
    private ServiceLocator habitat;

    @Override
    public void postConstruct() {
        events.register(this);
    }

    @Override
    public void preDestroy() {
        events.unregister(this);
    }

    @Override
    public void event(Event e) {
        if (!e.is(FEATURE_PROVISIONED)) {
            return;
        }
        @SuppressWarnings("unchecked")
        Set<String> features = (Set<String>) e.hook();
        retriggerConfigBeanInstallers(features);
    }

    private void retriggerConfigBeanInstallers(Set<String> features) {
        int n = 0;
        for (ConfigBeanInstaller installer : habitat.getAllServices(ConfigBeanInstaller.class)) {
            try {
                installer.postConstruct();
                n++;
            } catch (RuntimeException e) {
                logger.log(Level.WARNING, "特性装配后 config bean 补装失败 (installer="
                        + installer.getClass().getName() + ", 特性=" + features + ")", e);
            }
        }
        logger.info("特性装配后置处理: 重触发 config bean 安装器 " + n + " 个 (特性闭包 " + features + ")");
    }
}
