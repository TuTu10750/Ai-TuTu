package com.bood.hook;

import android.app.Activity;
import android.content.Context;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.HideDiscoverLayoutHook;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.Collection;
import java.util.Iterator;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: HideDiscoverLayoutHook.kt */
@Metadata(d1 = {"\u0000N\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010 \n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0004\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001\u001bB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\f\u001a\u00020\r2\u0006\u0010\u000e\u001a\u00020\u000fH\u0002J\u0010\u0010\u0010\u001a\u00020\r2\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0013\u001a\u00020\r2\u0006\u0010\u0014\u001a\u00020\u0015H\u0002J\u0010\u0010\u0016\u001a\u00020\r2\u0006\u0010\u0017\u001a\u00020\u0018H\u0002J\u0010\u0010\u0019\u001a\u00020\r2\u0006\u0010\u0017\u001a\u00020\u0018H\u0002J\u0010\u0010\u001a\u001a\u00020\r2\u0006\u0010\u0017\u001a\u00020\u0018H\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u001a\u0010\u0006\u001a\u000e\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\b0\u0007X\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\t\u001a\b\u0012\u0004\u0012\u00020\u000b0\nX\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u001c"}, d2 = {"Lcom/bood/hook/HideDiscoverLayoutHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAB_DISCOVER_CONTAINER_ID", "", "TAG", "scannedActivities", "Ljava/util/concurrent/ConcurrentHashMap;", "", "targets", "", "Lcom/bood/hook/HideDiscoverLayoutHook$HideTarget;", "completelyHideTab", "", "view", "Landroid/view/View;", "hideDiscoverTab", "homeActivity", "", "hideTargetViews", "rootView", "Landroid/view/ViewGroup;", "hookFragmentViewCreated", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookHomeActivity", "init", "HideTarget", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class HideDiscoverLayoutHook implements BaseHook {
    private static final String TAB_DISCOVER_CONTAINER_ID = "feed_badge_container";
    private static final String TAG = "llhook-HideDiscoverLayout";
    public static final HideDiscoverLayoutHook INSTANCE = new HideDiscoverLayoutHook();
    private static final List<HideTarget> targets = CollectionsKt.listOf((Object[]) new HideTarget[]{new HideTarget("ll_hello_layout", "switch_hide_hello_layout", "呼唤界面"), new HideTarget("ll_call_state", "switch_hide_hello_layout", "呼唤按钮"), new HideTarget("ll_recommend_view", "switch_hide_recommend_view", "推荐直播"), new HideTarget("recommend_view", "switch_hide_recommend_view", "推荐直播")});
    private static final ConcurrentHashMap<String, Boolean> scannedActivities = new ConcurrentHashMap<>();

    private HideDiscoverLayoutHook() {
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* compiled from: HideDiscoverLayoutHook.kt */
    @Metadata(d1 = {"\u0000\"\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000e\n\u0002\b\f\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0002\b\u0082\b\u0018\u00002\u00020\u0001B\u001d\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0003\u0012\u0006\u0010\u0005\u001a\u00020\u0003¢\u0006\u0002\u0010\u0006J\t\u0010\u000b\u001a\u00020\u0003HÆ\u0003J\t\u0010\f\u001a\u00020\u0003HÆ\u0003J\t\u0010\r\u001a\u00020\u0003HÆ\u0003J'\u0010\u000e\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00032\b\b\u0002\u0010\u0005\u001a\u00020\u0003HÆ\u0001J\u0013\u0010\u000f\u001a\u00020\u00102\b\u0010\u0011\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0012\u001a\u00020\u0013HÖ\u0001J\t\u0010\u0014\u001a\u00020\u0003HÖ\u0001R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0007\u0010\bR\u0011\u0010\u0005\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\t\u0010\bR\u0011\u0010\u0004\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\b¨\u0006\u0015"}, d2 = {"Lcom/bood/hook/HideDiscoverLayoutHook$HideTarget;", "", "idName", "", "switchKey", "label", "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", "getIdName", "()Ljava/lang/String;", "getLabel", "getSwitchKey", "component1", "component2", "component3", "copy", "equals", "", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    static final /* data */ class HideTarget {
        private final String idName;
        private final String label;
        private final String switchKey;

        public static /* synthetic */ HideTarget copy$default(HideTarget hideTarget, String str, String str2, String str3, int i, Object obj) {
            if ((i & 1) != 0) {
                str = hideTarget.idName;
            }
            if ((i & 2) != 0) {
                str2 = hideTarget.switchKey;
            }
            if ((i & 4) != 0) {
                str3 = hideTarget.label;
            }
            return hideTarget.copy(str, str2, str3);
        }

        /* renamed from: component1, reason: from getter */
        public final String getIdName() {
            return this.idName;
        }

        /* renamed from: component2, reason: from getter */
        public final String getSwitchKey() {
            return this.switchKey;
        }

        /* renamed from: component3, reason: from getter */
        public final String getLabel() {
            return this.label;
        }

        public final HideTarget copy(String idName, String switchKey, String label) {
            Intrinsics.checkNotNullParameter(idName, "idName");
            Intrinsics.checkNotNullParameter(switchKey, "switchKey");
            Intrinsics.checkNotNullParameter(label, "label");
            return new HideTarget(idName, switchKey, label);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof HideTarget)) {
                return false;
            }
            HideTarget hideTarget = (HideTarget) other;
            return Intrinsics.areEqual(this.idName, hideTarget.idName) && Intrinsics.areEqual(this.switchKey, hideTarget.switchKey) && Intrinsics.areEqual(this.label, hideTarget.label);
        }

        public int hashCode() {
            return (((this.idName.hashCode() * 31) + this.switchKey.hashCode()) * 31) + this.label.hashCode();
        }

        public String toString() {
            return "HideTarget(idName=" + this.idName + ", switchKey=" + this.switchKey + ", label=" + this.label + ")";
        }

        public HideTarget(String idName, String switchKey, String label) {
            Intrinsics.checkNotNullParameter(idName, "idName");
            Intrinsics.checkNotNullParameter(switchKey, "switchKey");
            Intrinsics.checkNotNullParameter(label, "label");
            this.idName = idName;
            this.switchKey = switchKey;
            this.label = label;
        }

        public final String getIdName() {
            return this.idName;
        }

        public final String getSwitchKey() {
            return this.switchKey;
        }

        public final String getLabel() {
            return this.label;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookFragmentViewCreated(lpparam);
        hookHomeActivity(lpparam);
    }

    private final void hookHomeActivity(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedHelpers.findAndHookMethod(XposedHelpers.findClass("com.soft.blued.ui.home.HomeActivity", lpparam.classLoader), "onCreate", new Object[]{Bundle.class, new HideDiscoverLayoutHook$hookHomeActivity$1()});
            XposedBridge.log("llhook-HideDiscoverLayout: HomeActivity hook 成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-HideDiscoverLayout: hookHomeActivity 失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void hideDiscoverTab(Object homeActivity) {
        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_hide_discover_tab", null, 2, null)) {
            try {
                Activity activity = homeActivity instanceof Activity ? (Activity) homeActivity : null;
                if (activity == null) {
                    return;
                }
                int identifier = activity.getResources().getIdentifier(TAB_DISCOVER_CONTAINER_ID, "id", activity.getPackageName());
                if (identifier == 0) {
                    XposedBridge.log("llhook-HideDiscoverLayout: 未找到资源ID feed_badge_container");
                    return;
                }
                View findViewById = activity.findViewById(identifier);
                if (findViewById == null) {
                    XposedBridge.log("llhook-HideDiscoverLayout: 未找到View feed_badge_container");
                } else {
                    completelyHideTab(findViewById);
                }
            } catch (Throwable th) {
                XposedBridge.log("llhook-HideDiscoverLayout: 隐藏\"发现\"Tab失败: " + th.getMessage());
            }
        }
    }

    private final void completelyHideTab(View view) {
        try {
            view.setVisibility(8);
            ViewGroup.LayoutParams layoutParams = view.getLayoutParams();
            if (layoutParams != null) {
                layoutParams.width = 0;
                layoutParams.height = 0;
                view.setLayoutParams(layoutParams);
            }
            view.setClickable(false);
            view.setFocusable(false);
            view.setOnClickListener(null);
            view.setOnTouchListener(null);
            view.setOnLongClickListener(null);
            view.setAlpha(0.0f);
            XposedBridge.log("llhook-HideDiscoverLayout: 已彻底隐藏底部\"发现\"Tab");
        } catch (Throwable th) {
            XposedBridge.log("llhook-HideDiscoverLayout: 彻底隐藏Tab失败: " + th.getMessage());
        }
    }

    private final void hookFragmentViewCreated(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("androidx.fragment.app.Fragment");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.HideDiscoverLayoutHook$hookFragmentViewCreated$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "onViewCreated") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], View.class)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.HideDiscoverLayoutHook$hookFragmentViewCreated$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    List list;
                    boolean z;
                    ConcurrentHashMap concurrentHashMap;
                    Intrinsics.checkNotNullParameter(param, "param");
                    list = HideDiscoverLayoutHook.targets;
                    List list2 = list;
                    if (!(list2 instanceof Collection) || !list2.isEmpty()) {
                        Iterator it = list2.iterator();
                        while (it.hasNext()) {
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, ((HideDiscoverLayoutHook.HideTarget) it.next()).getSwitchKey(), null, 2, null)) {
                                z = true;
                                break;
                            }
                        }
                    }
                    z = false;
                    if (z) {
                        Object obj = param.args[0];
                        View view = obj instanceof View ? (View) obj : null;
                        if (view == null) {
                            return;
                        }
                        Context context = view.getContext();
                        Activity activity = context instanceof Activity ? (Activity) context : null;
                        if (activity == null) {
                            return;
                        }
                        View decorView = activity.getWindow().getDecorView();
                        final ViewGroup viewGroup = decorView instanceof ViewGroup ? (ViewGroup) decorView : null;
                        if (viewGroup == null) {
                            return;
                        }
                        final String valueOf = String.valueOf(activity.hashCode());
                        concurrentHashMap = HideDiscoverLayoutHook.scannedActivities;
                        if (concurrentHashMap.containsKey(valueOf)) {
                            HideDiscoverLayoutHook.INSTANCE.hideTargetViews(viewGroup);
                        } else {
                            viewGroup.getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() { // from class: com.bood.hook.HideDiscoverLayoutHook$hookFragmentViewCreated$2.1
                                @Override // android.view.ViewTreeObserver.OnGlobalLayoutListener
                                public void onGlobalLayout() {
                                    ConcurrentHashMap concurrentHashMap2;
                                    try {
                                        viewGroup.getViewTreeObserver().removeOnGlobalLayoutListener(this);
                                    } catch (Throwable unused) {
                                    }
                                    concurrentHashMap2 = HideDiscoverLayoutHook.scannedActivities;
                                    concurrentHashMap2.put(valueOf, true);
                                    HideDiscoverLayoutHook.INSTANCE.hideTargetViews(viewGroup);
                                }
                            });
                        }
                    }
                }
            });
            XposedBridge.log("llhook-HideDiscoverLayout: Fragment.onViewCreated hook 成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-HideDiscoverLayout: hookFragmentViewCreated 失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void hideTargetViews(ViewGroup rootView) {
        View findViewById;
        Context context = rootView.getContext();
        for (HideTarget hideTarget : targets) {
            if (Config.isFeatureEnabled$default(Config.INSTANCE, hideTarget.getSwitchKey(), null, 2, null)) {
                try {
                    int identifier = context.getResources().getIdentifier(hideTarget.getIdName(), "id", context.getPackageName());
                    if (identifier != 0 && (findViewById = rootView.findViewById(identifier)) != null && findViewById.getVisibility() != 8) {
                        findViewById.setVisibility(8);
                        ViewGroup.LayoutParams layoutParams = findViewById.getLayoutParams();
                        if (layoutParams != null && layoutParams.height != 0) {
                            layoutParams.height = 0;
                            findViewById.setLayoutParams(layoutParams);
                        }
                        XposedBridge.log("llhook-HideDiscoverLayout: 已隐藏 " + hideTarget.getLabel() + "(" + hideTarget.getIdName() + ")");
                    }
                } catch (Throwable th) {
                    XposedBridge.log("llhook-HideDiscoverLayout: 隐藏 " + hideTarget.getLabel() + " 失败: " + th.getMessage());
                }
            }
        }
    }
}
