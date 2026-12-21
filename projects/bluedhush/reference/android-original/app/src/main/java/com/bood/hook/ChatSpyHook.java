package com.bood.hook;

import android.app.Application;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.File;
import java.io.FileFilter;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.lang.reflect.Method;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLConnection;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Result;
import kotlin.ResultKt;
import kotlin.Unit;
import kotlin.collections.ArraysKt;
import kotlin.concurrent.ThreadsKt;
import kotlin.io.ByteStreamsKt;
import kotlin.io.CloseableKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.MatchResult;
import kotlin.text.Regex;
import kotlin.text.StringsKt;

/* compiled from: ChatSpyHook.kt */
@Metadata(d1 = {"\u00008\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010 \n\u0000\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001\u0017B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\r\u001a\u00020\f2\u0006\u0010\u000e\u001a\u00020\u00072\u0006\u0010\u000f\u001a\u00020\u0007H\u0002J\f\u0010\u0010\u001a\b\u0012\u0002\b\u0003\u0018\u00010\u0004J\b\u0010\u0011\u001a\u00020\fH\u0002J\u0010\u0010\u0012\u001a\u00020\u00132\u0006\u0010\u0014\u001a\u00020\u0015H\u0016J\u0006\u0010\u0016\u001a\u00020\u0013R\u0014\u0010\u0003\u001a\b\u0012\u0002\b\u0003\u0018\u00010\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u001d\u0010\u0005\u001a\u000e\u0012\u0004\u0012\u00020\u0007\u0012\u0004\u0012\u00020\b0\u0006¢\u0006\b\n\u0000\u001a\u0004\b\t\u0010\nR\u0010\u0010\u000b\u001a\u0004\u0018\u00010\fX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u0018"}, d2 = {"Lcom/bood/hook/ChatSpyHook;", "Lcom/bood/hook/BaseHook;", "()V", "currentMsgList", "", "leakedDataCache", "Ljava/util/concurrent/ConcurrentHashMap;", "", "Lcom/bood/hook/ChatSpyHook$UserLeakedInfo;", "getLeakedDataCache", "()Ljava/util/concurrent/ConcurrentHashMap;", "rootStorageDir", "Ljava/io/File;", "findUserDir", "uid", "safeName", "getCurrentMsgList", "getRootStorageDir", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "resetStorageDir", "UserLeakedInfo", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ChatSpyHook implements BaseHook {
    private static List<?> currentMsgList;
    private static File rootStorageDir;
    public static final ChatSpyHook INSTANCE = new ChatSpyHook();
    private static final ConcurrentHashMap<String, UserLeakedInfo> leakedDataCache = new ConcurrentHashMap<>();

    private ChatSpyHook() {
    }

    /* compiled from: ChatSpyHook.kt */
    @Metadata(d1 = {"\u0000*\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0006\n\u0000\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u000b\n\u0002\b\u0011\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u000e\n\u0000\b\u0086\b\u0018\u00002\u00020\u0001B%\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007\u0012\u0006\u0010\b\u001a\u00020\u0007¢\u0006\u0002\u0010\tJ\t\u0010\u0011\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0012\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0013\u001a\u00020\u0007HÆ\u0003J\t\u0010\u0014\u001a\u00020\u0007HÆ\u0003J1\u0010\u0015\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00072\b\b\u0002\u0010\b\u001a\u00020\u0007HÆ\u0001J\u0013\u0010\u0016\u001a\u00020\u00072\b\u0010\u0017\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0018\u001a\u00020\u0019HÖ\u0001J\t\u0010\u001a\u001a\u00020\u001bHÖ\u0001R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\u000bR\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\rR\u0011\u0010\b\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u000e\u0010\rR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u000f\u0010\u0010¨\u0006\u001c"}, d2 = {"Lcom/bood/hook/ChatSpyHook$UserLeakedInfo;", "", "distance", "", "lastOperate", "", "hideDist", "", "hideTime", "(DJZZ)V", "getDistance", "()D", "getHideDist", "()Z", "getHideTime", "getLastOperate", "()J", "component1", "component2", "component3", "component4", "copy", "equals", "other", "hashCode", "", "toString", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class UserLeakedInfo {
        private final double distance;
        private final boolean hideDist;
        private final boolean hideTime;
        private final long lastOperate;

        public static /* synthetic */ UserLeakedInfo copy$default(UserLeakedInfo userLeakedInfo, double d, long j, boolean z, boolean z2, int i, Object obj) {
            if ((i & 1) != 0) {
                d = userLeakedInfo.distance;
            }
            double d2 = d;
            if ((i & 2) != 0) {
                j = userLeakedInfo.lastOperate;
            }
            long j2 = j;
            if ((i & 4) != 0) {
                z = userLeakedInfo.hideDist;
            }
            boolean z3 = z;
            if ((i & 8) != 0) {
                z2 = userLeakedInfo.hideTime;
            }
            return userLeakedInfo.copy(d2, j2, z3, z2);
        }

        /* renamed from: component1, reason: from getter */
        public final double getDistance() {
            return this.distance;
        }

        /* renamed from: component2, reason: from getter */
        public final long getLastOperate() {
            return this.lastOperate;
        }

        /* renamed from: component3, reason: from getter */
        public final boolean getHideDist() {
            return this.hideDist;
        }

        /* renamed from: component4, reason: from getter */
        public final boolean getHideTime() {
            return this.hideTime;
        }

        public final UserLeakedInfo copy(double distance, long lastOperate, boolean hideDist, boolean hideTime) {
            return new UserLeakedInfo(distance, lastOperate, hideDist, hideTime);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof UserLeakedInfo)) {
                return false;
            }
            UserLeakedInfo userLeakedInfo = (UserLeakedInfo) other;
            return Double.compare(this.distance, userLeakedInfo.distance) == 0 && this.lastOperate == userLeakedInfo.lastOperate && this.hideDist == userLeakedInfo.hideDist && this.hideTime == userLeakedInfo.hideTime;
        }

        public int hashCode() {
            return (((((Double.hashCode(this.distance) * 31) + Long.hashCode(this.lastOperate)) * 31) + Boolean.hashCode(this.hideDist)) * 31) + Boolean.hashCode(this.hideTime);
        }

        public String toString() {
            return "UserLeakedInfo(distance=" + this.distance + ", lastOperate=" + this.lastOperate + ", hideDist=" + this.hideDist + ", hideTime=" + this.hideTime + ")";
        }

        public UserLeakedInfo(double d, long j, boolean z, boolean z2) {
            this.distance = d;
            this.lastOperate = j;
            this.hideDist = z;
            this.hideTime = z2;
        }

        public final double getDistance() {
            return this.distance;
        }

        public final boolean getHideDist() {
            return this.hideDist;
        }

        public final boolean getHideTime() {
            return this.hideTime;
        }

        public final long getLastOperate() {
            return this.lastOperate;
        }
    }

    public final ConcurrentHashMap<String, UserLeakedInfo> getLeakedDataCache() {
        return leakedDataCache;
    }

    private final File getRootStorageDir() {
        if (rootStorageDir == null) {
            String customSavePath$default = Config.getCustomSavePath$default(Config.INSTANCE, null, 1, null);
            if (customSavePath$default.length() > 0) {
                File file = new File(customSavePath$default);
                if (!file.exists()) {
                    file.mkdirs();
                }
                rootStorageDir = file;
            } else {
                Object invoke = Class.forName("android.app.ActivityThread").getMethod("currentApplication", new Class[0]).invoke(null, new Object[0]);
                Application application = invoke instanceof Application ? (Application) invoke : null;
                if (application == null) {
                    throw new IllegalStateException("无法获取 Application 实例");
                }
                rootStorageDir = new File(application.getExternalFilesDir(null), ".llhook_blued");
            }
            File file2 = rootStorageDir;
            Intrinsics.checkNotNull(file2);
            if (!file2.exists()) {
                File file3 = rootStorageDir;
                Intrinsics.checkNotNull(file3);
                file3.mkdirs();
            }
            try {
                File file4 = rootStorageDir;
                Intrinsics.checkNotNull(file4);
                File file5 = new File(file4, ".nomedia");
                if (!file5.exists()) {
                    file5.createNewFile();
                }
            } catch (Throwable unused) {
            }
        }
        File file6 = rootStorageDir;
        Intrinsics.checkNotNull(file6);
        return file6;
    }

    public final void resetStorageDir() {
        rootStorageDir = null;
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            try {
                Result.Companion companion = Result.INSTANCE;
                ChatSpyHook chatSpyHook = this;
                Class findClassIfExists = XposedHelpers.findClassIfExists("com.google.gson.Gson", lpparam.classLoader);
                if (findClassIfExists != null) {
                    XposedBridge.hookAllMethods(findClassIfExists, "fromJson", new XC_MethodHook() { // from class: com.bood.hook.ChatSpyHook$init$1$1
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            Object[] args = param.args;
                            Intrinsics.checkNotNullExpressionValue(args, "args");
                            Object firstOrNull = ArraysKt.firstOrNull(args);
                            final String str = firstOrNull instanceof String ? (String) firstOrNull : null;
                            if (str == null) {
                                return;
                            }
                            String str2 = str;
                            if (StringsKt.contains$default((CharSequence) str2, (CharSequence) "\"data\":[{", false, 2, (Object) null) && StringsKt.contains$default((CharSequence) str2, (CharSequence) "\"uid\"", false, 2, (Object) null)) {
                                final ChatSpyHook chatSpyHook2 = ChatSpyHook.this;
                                ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.ChatSpyHook$init$1$1$beforeHookedMethod$1
                                    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                                    {
                                        super(0);
                                    }

                                    @Override // kotlin.jvm.functions.Function0
                                    public /* bridge */ /* synthetic */ Unit invoke() {
                                        invoke2();
                                        return Unit.INSTANCE;
                                    }

                                    /* JADX WARN: Multi-variable type inference failed */
                                    /* JADX WARN: Removed duplicated region for block: B:39:0x00ac  */
                                    /* JADX WARN: Removed duplicated region for block: B:42:0x00bb  */
                                    /* JADX WARN: Removed duplicated region for block: B:45:0x00bc  */
                                    /* JADX WARN: Removed duplicated region for block: B:47:0x00ad  */
                                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                                    /*
                                        Code decompiled incorrectly, please refer to instructions dump.
                                        To view partially-correct add '--show-bad-code' argument
                                    */
                                    public final void invoke2() {
                                        /*
                                            Method dump skipped, instructions count: 236
                                            To view this dump add '--comments-level debug' option
                                        */
                                        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatSpyHook$init$1$1$beforeHookedMethod$1.invoke2():void");
                                    }
                                }, 31, null);
                            }
                        }
                    });
                }
                Result.m265constructorimpl(Unit.INSTANCE);
            } catch (Throwable th) {
                Result.Companion companion2 = Result.INSTANCE;
                Result.m265constructorimpl(ResultKt.createFailure(th));
            }
            lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_FRAGMENT);
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_PRESENT);
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ChatSpyHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "onMsgDataChanged") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], List.class)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.ChatSpyHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    File findUserDir;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    List list = obj instanceof List ? (List) obj : null;
                    if (list == null) {
                        return;
                    }
                    ChatSpyHook chatSpyHook2 = ChatSpyHook.INSTANCE;
                    ChatSpyHook.currentMsgList = list;
                    for (Object obj2 : list) {
                        if (obj2 != null) {
                            try {
                                Object callMethod = XposedHelpers.callMethod(obj2, "isFromSelf", new Object[0]);
                                Intrinsics.checkNotNull(callMethod, "null cannot be cast to non-null type kotlin.Boolean");
                                if (!((Boolean) callMethod).booleanValue()) {
                                    Object objectField = XposedHelpers.getObjectField(obj2, "msgType");
                                    Number number = objectField instanceof Number ? (Number) objectField : null;
                                    int intValue = number != null ? number.intValue() : -1;
                                    if (intValue == 2 || intValue == 5 || intValue == 24 || intValue == 25) {
                                        String valueOf = String.valueOf(XposedHelpers.getLongField(obj2, "fromId"));
                                        Object objectField2 = XposedHelpers.getObjectField(obj2, "fromNickName");
                                        String str = objectField2 instanceof String ? (String) objectField2 : null;
                                        if (str == null) {
                                            str = "未知";
                                        }
                                        String replace = new Regex("[\\\\/:*?\"<>|]").replace(str, "_");
                                        Object objectField3 = XposedHelpers.getObjectField(obj2, "msgContent");
                                        String str2 = objectField3 instanceof String ? (String) objectField3 : null;
                                        if (str2 == null) {
                                            str2 = "";
                                        }
                                        MatchResult find$default = Regex.find$default(new Regex("(https?://[^\\s\"'|}]+)"), str2, 0, 2, null);
                                        if (find$default != null) {
                                            final String value = find$default.getValue();
                                            findUserDir = ChatSpyHook.INSTANCE.findUserDir(valueOf, replace);
                                            if (!findUserDir.exists()) {
                                                findUserDir.mkdirs();
                                            }
                                            if (!new File(findUserDir, "disable_autosave.jpg").exists()) {
                                                String str3 = StringsKt.substringBefore$default(StringsKt.substringAfterLast$default(value, "/", (String) null, 2, (Object) null), "?", (String) null, 2, (Object) null) + ".jpg";
                                                final File file = new File(findUserDir, str3);
                                                File file2 = new File(findUserDir, "deleted_" + str3);
                                                if (!file.exists() && !file2.exists()) {
                                                    ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.ChatSpyHook$init$3$1$1
                                                        /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                                                        {
                                                            super(0);
                                                        }

                                                        @Override // kotlin.jvm.functions.Function0
                                                        public /* bridge */ /* synthetic */ Unit invoke() {
                                                            invoke2();
                                                            return Unit.INSTANCE;
                                                        }

                                                        /* renamed from: invoke, reason: avoid collision after fix types in other method */
                                                        public final void invoke2() {
                                                            try {
                                                                URLConnection openConnection = new URL(value).openConnection();
                                                                Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
                                                                HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
                                                                httpURLConnection.setConnectTimeout(5000);
                                                                FileOutputStream inputStream = httpURLConnection.getInputStream();
                                                                try {
                                                                    InputStream inputStream2 = inputStream;
                                                                    inputStream = new FileOutputStream(file);
                                                                    try {
                                                                        Intrinsics.checkNotNull(inputStream2);
                                                                        ByteStreamsKt.copyTo$default(inputStream2, inputStream, 0, 2, null);
                                                                        CloseableKt.closeFinally(inputStream, null);
                                                                        CloseableKt.closeFinally(inputStream, null);
                                                                    } finally {
                                                                    }
                                                                } finally {
                                                                }
                                                            } catch (Throwable unused) {
                                                            }
                                                        }
                                                    }, 31, null);
                                                }
                                            }
                                        }
                                    }
                                }
                            } catch (Throwable unused) {
                            }
                        }
                    }
                }
            });
        } catch (Throwable th2) {
            th2.printStackTrace();
        }
    }

    public final List<?> getCurrentMsgList() {
        return currentMsgList;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final File findUserDir(final String uid, String safeName) {
        File rootStorageDir2 = getRootStorageDir();
        if (!rootStorageDir2.exists()) {
            rootStorageDir2.mkdirs();
        }
        File[] listFiles = rootStorageDir2.listFiles(new FileFilter() { // from class: com.bood.hook.ChatSpyHook$$ExternalSyntheticLambda0
            @Override // java.io.FileFilter
            public final boolean accept(File file) {
                boolean findUserDir$lambda$1;
                findUserDir$lambda$1 = ChatSpyHook.findUserDir$lambda$1(uid, file);
                return findUserDir$lambda$1;
            }
        });
        boolean z = true;
        if (listFiles != null) {
            if (!(listFiles.length == 0)) {
                z = false;
            }
        }
        if (z) {
            return new File(rootStorageDir2, uid + "_" + safeName);
        }
        File file = listFiles[0];
        Intrinsics.checkNotNullExpressionValue(file, "get(...)");
        return file;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean findUserDir$lambda$1(String uid, File file) {
        Intrinsics.checkNotNullParameter(uid, "$uid");
        if (!file.isDirectory()) {
            return false;
        }
        String name = file.getName();
        Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
        return StringsKt.startsWith$default(name, new StringBuilder().append(uid).append("_").toString(), false, 2, (Object) null);
    }
}
