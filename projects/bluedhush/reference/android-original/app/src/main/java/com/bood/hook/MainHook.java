package com.bood.hook;

import android.app.Activity;
import android.app.Application;
import android.content.Context;
import android.content.ContextWrapper;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.init.EzXHelperInit;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.IXposedHookZygoteInit;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XC_MethodReplacement;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.JvmStatic;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.DefaultConstructorMarker;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: MainHook.kt */
@Metadata(d1 = {"\u0000.\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0002\u0018\u0000 \u000f2\u00020\u00012\u00020\u0002:\u0001\u000fB\u0005¢\u0006\u0002\u0010\u0003J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016J\u0010\u0010\u000b\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\f\u001a\u00020\b2\u0006\u0010\r\u001a\u00020\u000eH\u0016R\u000e\u0010\u0004\u001a\u00020\u0005X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0005X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u0010"}, d2 = {"Lcom/bood/hook/MainHook;", "Lde/robv/android/xposed/IXposedHookLoadPackage;", "Lde/robv/android/xposed/IXposedHookZygoteInit;", "()V", "hasShownToast", "", "isInitialized", "handleLoadPackage", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "initAllModules", "initZygote", "startupParam", "Lde/robv/android/xposed/IXposedHookZygoteInit$StartupParam;", "Companion", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class MainHook implements IXposedHookLoadPackage, IXposedHookZygoteInit {

    /* renamed from: Companion, reason: from kotlin metadata */
    public static final Companion INSTANCE = new Companion(null);
    private static volatile String modulePath;
    private volatile boolean hasShownToast;
    private volatile boolean isInitialized;

    public static final String getModulePath() {
        return INSTANCE.getModulePath();
    }

    /* compiled from: MainHook.kt */
    @Metadata(d1 = {"\u0000\u0014\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0005\b\u0086\u0003\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002R*\u0010\u0005\u001a\u0004\u0018\u00010\u00042\b\u0010\u0003\u001a\u0004\u0018\u00010\u00048\u0006@BX\u0087\u000e¢\u0006\u000e\n\u0000\u0012\u0004\b\u0006\u0010\u0002\u001a\u0004\b\u0007\u0010\b¨\u0006\t"}, d2 = {"Lcom/bood/hook/MainHook$Companion;", "", "()V", "<set-?>", "", "modulePath", "getModulePath$annotations", "getModulePath", "()Ljava/lang/String;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final class Companion {
        public /* synthetic */ Companion(DefaultConstructorMarker defaultConstructorMarker) {
            this();
        }

        @JvmStatic
        public static /* synthetic */ void getModulePath$annotations() {
        }

        private Companion() {
        }

        public final String getModulePath() {
            return MainHook.modulePath;
        }
    }

    public void initZygote(IXposedHookZygoteInit.StartupParam startupParam) {
        Intrinsics.checkNotNullParameter(startupParam, "startupParam");
        modulePath = startupParam.modulePath;
        XposedBridge.log("llhook-MainHook: modulePath=" + startupParam.modulePath);
    }

    public void handleLoadPackage(final XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        if (Intrinsics.areEqual(lpparam.packageName, "com.bood.hook")) {
            try {
                XposedHelpers.findAndHookMethod("com.bood.hook.MainActivity", lpparam.classLoader, "isModuleActive", new Object[]{new XC_MethodReplacement() { // from class: com.bood.hook.MainHook$handleLoadPackage$1
                    protected Object replaceHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        return true;
                    }
                }});
                return;
            } catch (Throwable unused) {
                return;
            }
        }
        Config config = Config.INSTANCE;
        String packageName = lpparam.packageName;
        Intrinsics.checkNotNullExpressionValue(packageName, "packageName");
        if (config.isTargetPackage(packageName)) {
            Config config2 = Config.INSTANCE;
            String packageName2 = lpparam.packageName;
            Intrinsics.checkNotNullExpressionValue(packageName2, "packageName");
            config2.setCurrentTargetPackage(packageName2);
            try {
                lpparam.classLoader.loadClass("com.soft.blued.ui.home.HomeActivity");
                initAllModules(lpparam);
            } catch (ClassNotFoundException unused2) {
                try {
                    XposedBridge.hookAllMethods(ContextWrapper.class, "attachBaseContext", new XC_MethodHook() { // from class: com.bood.hook.MainHook$handleLoadPackage$contextWrapperHook$1
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MainHook.this.isInitialized;
                            if (z) {
                                return;
                            }
                            Object obj = param.args[0];
                            Context context = obj instanceof Context ? (Context) obj : null;
                            if (context == null) {
                                return;
                            }
                            MainHook mainHook = MainHook.this;
                            XC_LoadPackage.LoadPackageParam loadPackageParam = lpparam;
                            ClassLoader classLoader = context.getClassLoader();
                            Intrinsics.checkNotNullExpressionValue(classLoader, "getClassLoader(...)");
                            MainHook.handleLoadPackage$tryInitWithClassLoader(mainHook, loadPackageParam, classLoader, "attachBaseContext.context");
                        }
                    });
                    XposedBridge.hookAllMethods(Application.class, "attach", new XC_MethodHook() { // from class: com.bood.hook.MainHook$handleLoadPackage$2
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            Context baseContext;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MainHook.this.isInitialized;
                            if (z) {
                                return;
                            }
                            Object obj = param.thisObject;
                            Application application = obj instanceof Application ? (Application) obj : null;
                            if (application == null || (baseContext = application.getBaseContext()) == null) {
                                return;
                            }
                            MainHook mainHook = MainHook.this;
                            XC_LoadPackage.LoadPackageParam loadPackageParam = lpparam;
                            ClassLoader classLoader = baseContext.getClassLoader();
                            Intrinsics.checkNotNullExpressionValue(classLoader, "getClassLoader(...)");
                            MainHook.handleLoadPackage$tryInitWithClassLoader(mainHook, loadPackageParam, classLoader, "Application.attach");
                        }
                    });
                    XposedBridge.hookAllMethods(Application.class, "onCreate", new XC_MethodHook() { // from class: com.bood.hook.MainHook$handleLoadPackage$3
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            boolean z2;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MainHook.this.isInitialized;
                            if (z) {
                                return;
                            }
                            Object obj = param.thisObject;
                            Application application = obj instanceof Application ? (Application) obj : null;
                            if (application == null) {
                                return;
                            }
                            MainHook mainHook = MainHook.this;
                            XC_LoadPackage.LoadPackageParam loadPackageParam = lpparam;
                            ClassLoader classLoader = application.getClassLoader();
                            Intrinsics.checkNotNullExpressionValue(classLoader, "getClassLoader(...)");
                            MainHook.handleLoadPackage$tryInitWithClassLoader(mainHook, loadPackageParam, classLoader, "Application.onCreate");
                            z2 = MainHook.this.isInitialized;
                            if (z2) {
                                return;
                            }
                            try {
                                Context baseContext = application.getBaseContext();
                                if (baseContext != null) {
                                    MainHook mainHook2 = MainHook.this;
                                    XC_LoadPackage.LoadPackageParam loadPackageParam2 = lpparam;
                                    ClassLoader classLoader2 = baseContext.getClassLoader();
                                    Intrinsics.checkNotNullExpressionValue(classLoader2, "getClassLoader(...)");
                                    MainHook.handleLoadPackage$tryInitWithClassLoader(mainHook2, loadPackageParam2, classLoader2, "Application.onCreate.baseContext");
                                }
                            } catch (Throwable unused3) {
                            }
                        }
                    });
                    XposedBridge.hookAllMethods(Activity.class, "onCreate", new XC_MethodHook() { // from class: com.bood.hook.MainHook$handleLoadPackage$4
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MainHook.this.isInitialized;
                            if (z) {
                                return;
                            }
                            Object obj = param.thisObject;
                            Activity activity = obj instanceof Activity ? (Activity) obj : null;
                            if (activity == null) {
                                return;
                            }
                            Config config3 = Config.INSTANCE;
                            String packageName3 = activity.getPackageName();
                            Intrinsics.checkNotNullExpressionValue(packageName3, "getPackageName(...)");
                            if (config3.isTargetPackage(packageName3)) {
                                MainHook mainHook = MainHook.this;
                                XC_LoadPackage.LoadPackageParam loadPackageParam = lpparam;
                                ClassLoader classLoader = activity.getClassLoader();
                                Intrinsics.checkNotNullExpressionValue(classLoader, "getClassLoader(...)");
                                MainHook.handleLoadPackage$tryInitWithClassLoader(mainHook, loadPackageParam, classLoader, "Activity.onCreate");
                            }
                        }
                    });
                } catch (Throwable th) {
                    th.printStackTrace();
                }
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean handleLoadPackage$tryInitWithClassLoader(MainHook mainHook, XC_LoadPackage.LoadPackageParam loadPackageParam, ClassLoader classLoader, String str) {
        if (mainHook.isInitialized) {
            return true;
        }
        try {
            classLoader.loadClass("com.soft.blued.ui.home.HomeActivity");
            mainHook.isInitialized = true;
            loadPackageParam.classLoader = classLoader;
            XposedBridge.log("llhook: 探壳成功! 来源: " + str);
            mainHook.initAllModules(loadPackageParam);
            return true;
        } catch (Throwable th) {
            XposedBridge.log("llhook: 探壳失败(" + str + "): " + th.getMessage());
            return false;
        }
    }

    private final void initAllModules(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            EzXHelperInit.INSTANCE.initHandleLoadPackage(lpparam);
            EzXHelperInit.INSTANCE.setLogTag("llhook");
            try {
                Class<?> loadClass = lpparam.classLoader.loadClass("com.soft.blued.ui.welcome.FirstActivity");
                Intrinsics.checkNotNull(loadClass);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.MainHook$initAllModules$1
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreate"));
                    }
                }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.MainHook$initAllModules$2
                    {
                        super(1);
                    }

                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        boolean z;
                        Intrinsics.checkNotNullParameter(param, "param");
                        z = MainHook.this.hasShownToast;
                        if (z) {
                            return;
                        }
                        MainHook.this.hasShownToast = true;
                        Object obj = param.thisObject;
                        Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                        Toast.makeText((Activity) obj, "模块已加载", 1).show();
                    }
                });
            } catch (Throwable unused) {
            }
            try {
                Class<?> loadClass2 = lpparam.classLoader.loadClass("com.blued.android.core.ui.TerminalActivity");
                Intrinsics.checkNotNull(loadClass2);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.MainHook$initAllModules$3
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreate"));
                    }
                }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.MainHook$initAllModules$4
                    {
                        super(1);
                    }

                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        boolean z;
                        Intrinsics.checkNotNullParameter(param, "param");
                        z = MainHook.this.hasShownToast;
                        if (z) {
                            return;
                        }
                        MainHook.this.hasShownToast = true;
                        Object obj = param.thisObject;
                        Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                        Toast.makeText((Activity) obj, "模块已加载", 1).show();
                    }
                });
            } catch (Throwable unused2) {
            }
            FloatingUI.INSTANCE.init(lpparam);
            AdsHook.INSTANCE.init(lpparam);
            AntiRecallHook.INSTANCE.init(lpparam);
            VipHook.INSTANCE.init(lpparam);
            PrivatePhotoHook.INSTANCE.init(lpparam);
            ChatAdvanceHook.INSTANCE.init(lpparam);
            VirtualLocationHook.INSTANCE.init(lpparam);
            // [excluded module init omitted]
            FeedHook.INSTANCE.init(lpparam);
            TokenHook.INSTANCE.init(lpparam);
            ChatSpyHook.INSTANCE.init(lpparam);
            ChatGalleryHook.INSTANCE.init(lpparam);
            LiveBlockHook.INSTANCE.init(lpparam);
            SkipSplashHook.INSTANCE.init(lpparam);
            FastBootHook.INSTANCE.init(lpparam);
            DeviceSpoofHook.INSTANCE.init(lpparam);
            // [excluded module init omitted]
            WatermarkHook.INSTANCE.init(lpparam);
            ShareIDHook.INSTANCE.init(lpparam);
            AutoVisitHook.INSTANCE.init(lpparam);
            Ban2Hook.INSTANCE.init(lpparam);
            DeletedUserMarkHook.INSTANCE.init(lpparam);
            StableMessageHook.INSTANCE.init(lpparam);
            ProfileHook.INSTANCE.init(lpparam);
            IpLocationHook.INSTANCE.init(lpparam);
            RealLocationHook.INSTANCE.init(lpparam);
            NearbyPeopleHook.INSTANCE.init(lpparam);
            EventTrackHook.INSTANCE.init(lpparam);
            BlacklistHook.INSTANCE.init(lpparam);
            CleanMinePageHook.INSTANCE.init(lpparam);
            CleanMinePageVipHook.INSTANCE.init(lpparam);
            HideDiscoverLayoutHook.INSTANCE.init(lpparam);
            HideVoiceRoomLayoutHook.INSTANCE.init(lpparam);
            ModuleSettingsHook.INSTANCE.init(lpparam);
            BlacklistQuickJumpHook.INSTANCE.init(lpparam);
            MapHdAvatarHook.INSTANCE.init(lpparam);
            // [excluded module init omitted]
            NearbyRoleHook.INSTANCE.init(lpparam);
            SkipUsersHook.INSTANCE.init(lpparam);
            HidePurpleCardHook.INSTANCE.init(lpparam);
            NetworkSpoofHook.INSTANCE.init(lpparam);
            ClearTagsCacheHook.INSTANCE.init(lpparam);
            MessageTabLongPressHook.INSTANCE.init(lpparam);
            SyncHistoryHook.INSTANCE.init(lpparam);
            QuickPhraseHook.INSTANCE.init(lpparam);
            PrivateAlbumGrantHook.INSTANCE.init(lpparam);
            GlobalHookManager.INSTANCE.initGlobalHooks(lpparam);
        } catch (Throwable th) {
            th.printStackTrace();
        }
    }
}
