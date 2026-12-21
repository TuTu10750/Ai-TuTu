package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.AndroidAppHelper;
import android.app.Application;
import android.content.Context;
import android.content.DialogInterface;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.AbsListView;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.os.EnvironmentCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.File;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.WeakHashMap;
import java.util.concurrent.atomic.AtomicBoolean;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.io.FilesKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.DefaultConstructorMarker;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Charsets;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: SkipUsersHook.kt */
@Metadata(d1 = {"\u0000\u0092\u0001\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0005\n\u0002\u0010\b\n\u0002\b\u0003\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010%\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010$\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010#\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\t\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0010\"\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0016\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001\\B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J(\u0010\u001f\u001a\u00020 2\u0006\u0010!\u001a\u00020\"2\u0006\u0010#\u001a\u00020\u00042\u0006\u0010$\u001a\u00020\u00042\u0006\u0010%\u001a\u00020\u0004H\u0002J\"\u0010&\u001a\u00020 2\u0006\u0010'\u001a\u00020(2\u0006\u0010)\u001a\u00020\u00042\b\b\u0002\u0010*\u001a\u00020\u000eH\u0002J \u0010+\u001a\u00020\u000e2\u0006\u0010,\u001a\u00020-2\u0006\u0010.\u001a\u00020/2\u0006\u00100\u001a\u00020\u0015H\u0002J\u0012\u00101\u001a\u00020 2\n\b\u0002\u0010!\u001a\u0004\u0018\u00010\"J\b\u00102\u001a\u00020 H\u0002J\u0010\u00103\u001a\u00020 2\u0006\u0010,\u001a\u00020-H\u0002J\u001a\u00104\u001a\u0004\u0018\u00010\u00042\u0006\u00105\u001a\u00020\u00042\u0006\u00106\u001a\u00020\u0004H\u0002J\u0012\u00107\u001a\u0004\u0018\u00010\u00042\u0006\u0010.\u001a\u00020/H\u0002J\u001e\u00108\u001a\u0010\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u0004\u0018\u0001092\u0006\u0010.\u001a\u00020/H\u0002J\u0012\u0010:\u001a\u0004\u0018\u00010\u00152\u0006\u0010;\u001a\u00020(H\u0002J\n\u0010<\u001a\u0004\u0018\u00010\u0004H\u0002J\f\u0010=\u001a\b\u0012\u0004\u0012\u00020\u00040>J\u0006\u0010?\u001a\u00020\nJ\u0006\u0010@\u001a\u00020\nJ\u0018\u0010A\u001a\u00020 2\u0006\u0010,\u001a\u00020-2\u0006\u0010B\u001a\u00020CH\u0002J\u0010\u0010D\u001a\u00020 2\u0006\u0010,\u001a\u00020-H\u0002J\u0010\u0010E\u001a\u00020 2\u0006\u0010F\u001a\u00020GH\u0016J\u0010\u0010H\u001a\u00020\u000e2\u0006\u0010!\u001a\u00020\"H\u0002J\u0006\u0010I\u001a\u00020\u000eJ\b\u0010J\u001a\u00020 H\u0002J\b\u0010K\u001a\u00020 H\u0002J\b\u0010L\u001a\u00020\u000eH\u0002J\b\u0010M\u001a\u00020 H\u0002J\u0018\u0010N\u001a\u00020 2\u0006\u0010!\u001a\u00020\"2\u0006\u0010)\u001a\u00020\u0004H\u0002J\u0010\u0010O\u001a\u00020 2\u0006\u0010!\u001a\u00020\"H\u0002J\u000e\u0010P\u001a\u00020 2\u0006\u0010Q\u001a\u00020\u000eJ\u000e\u0010R\u001a\u00020 2\u0006\u0010S\u001a\u00020\nJ\u000e\u0010T\u001a\u00020\u000e2\u0006\u0010)\u001a\u00020\u0004J\u0010\u0010U\u001a\u00020 2\u0006\u0010,\u001a\u00020-H\u0002J\u000e\u0010V\u001a\u00020 2\u0006\u0010!\u001a\u00020\"J\u000e\u0010W\u001a\u00020 2\u0006\u0010!\u001a\u00020\"J\u0018\u0010X\u001a\u00020 2\u0006\u0010,\u001a\u00020-2\u0006\u0010Y\u001a\u00020\u001bH\u0002J\u0018\u0010Z\u001a\u00020 2\u0006\u00100\u001a\u00020\u00152\u0006\u0010[\u001a\u00020\u000eH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\t\u001a\u00020\nX\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\nX\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\f\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\r\u001a\u00020\u000eX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u000f\u001a\u00020\u0010X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0011\u001a\u00020\u0012X\u0082\u0004¢\u0006\u0002\n\u0000RN\u0010\u0013\u001aB\u0012\f\u0012\n \u0016*\u0004\u0018\u00010\u00150\u0015\u0012\f\u0012\n \u0016*\u0004\u0018\u00010\n0\n \u0016* \u0012\f\u0012\n \u0016*\u0004\u0018\u00010\u00150\u0015\u0012\f\u0012\n \u0016*\u0004\u0018\u00010\n0\n\u0018\u00010\u00170\u0014X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0018\u001a\u00020\u000eX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0019\u001a\u00020\nX\u0082\u000e¢\u0006\u0002\n\u0000R\u001a\u0010\u001a\u001a\u000e\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u001b0\u0014X\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\u001c\u001a\b\u0012\u0004\u0012\u00020\u00040\u001dX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u001e\u001a\u00020\u000eX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006]"}, d2 = {"Lcom/bood/hook/SkipUsersHook;", "Lcom/bood/hook/BaseHook;", "()V", "KEY_SKIP_ENABLED", "", "KEY_SKIP_LIST", "KEY_SKIP_LIST_UIDS", "KEY_SKIP_MODE", "LOCAL_PREFS", "MODE_HIDE_USER", "", "MODE_STRIKETHROUGH", "TAG", "fullListLoaded", "", "listLoadStarted", "Ljava/util/concurrent/atomic/AtomicBoolean;", "mainHandler", "Landroid/os/Handler;", "originalNameColors", "", "Landroid/widget/TextView;", "kotlin.jvm.PlatformType", "", "skipEnabled", "skipMode", "skipUserMap", "Lcom/bood/hook/SkipUsersHook$SkipUserEntry;", "skipUserUids", "", "uidsLoaded", "addToSkipList", "", "context", "Landroid/content/Context;", "internalUid", "avatarUrl", "nickname", "applyStrikeThrough", "itemView", "Landroid/view/View;", "uid", "forceStrikethrough", "attachButtonLeftToCollection", "activity", "Landroid/app/Activity;", "fragmentInstance", "", "button", "clearSkipList", "ensureLoaded", "exportSkipList", "exportViaFile", "fileName", "content", "extractUid", "extractUserInfo", "Lkotlin/Pair;", "findTextViewWithName", "view", "getCurrentUserUid", "getSkipList", "", "getSkipListSize", "getSkipMode", "handleImportFromFile", "file", "Ljava/io/File;", "importSkipList", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "isDarkMode", "isSkipEnabled", "loadSkipList", "loadSkipListWithRetry", "loadUidSet", "loadUidSetWithRetry", "removeFromSkipList", "saveSkipList", "setSkipEnabled", "enabled", "setSkipMode", "mode", "shouldSkipUser", "showImportExportDialog", "showModeDialog", "showSkipListDialog", "showUserActionDialog", "entry", "updateButtonState", "isInList", "SkipUserEntry", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class SkipUsersHook implements BaseHook {
    private static final String KEY_SKIP_ENABLED = "skip_enabled";
    private static final String KEY_SKIP_LIST = "skip_users_list_v2";
    private static final String KEY_SKIP_LIST_UIDS = "skip_users_uids";
    private static final String KEY_SKIP_MODE = "skip_mode";
    private static final String LOCAL_PREFS = "llhook_blued_local_v2";
    public static final int MODE_HIDE_USER = 1;
    public static final int MODE_STRIKETHROUGH = 0;
    private static final String TAG = "SkipUsersHook";
    private static boolean fullListLoaded;
    private static boolean skipEnabled;
    private static int skipMode;
    private static boolean uidsLoaded;
    public static final SkipUsersHook INSTANCE = new SkipUsersHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final Map<String, SkipUserEntry> skipUserMap = new LinkedHashMap();
    private static final Set<String> skipUserUids = new LinkedHashSet();
    private static final Map<TextView, Integer> originalNameColors = Collections.synchronizedMap(new WeakHashMap());
    private static final AtomicBoolean listLoadStarted = new AtomicBoolean(false);

    private SkipUsersHook() {
    }

    /* compiled from: SkipUsersHook.kt */
    @Metadata(d1 = {"\u0000\"\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u000f\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B!\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\b\b\u0002\u0010\u0004\u001a\u00020\u0003\u0012\b\b\u0002\u0010\u0005\u001a\u00020\u0003¢\u0006\u0002\u0010\u0006J\t\u0010\u000e\u001a\u00020\u0003HÆ\u0003J\t\u0010\u000f\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0010\u001a\u00020\u0003HÆ\u0003J'\u0010\u0011\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00032\b\b\u0002\u0010\u0005\u001a\u00020\u0003HÆ\u0001J\u0013\u0010\u0012\u001a\u00020\u00132\b\u0010\u0014\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0015\u001a\u00020\u0016HÖ\u0001J\t\u0010\u0017\u001a\u00020\u0003HÖ\u0001R\u001a\u0010\u0004\u001a\u00020\u0003X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u0007\u0010\b\"\u0004\b\t\u0010\nR\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u000b\u0010\bR\u001a\u0010\u0005\u001a\u00020\u0003X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\f\u0010\b\"\u0004\b\r\u0010\n¨\u0006\u0018"}, d2 = {"Lcom/bood/hook/SkipUsersHook$SkipUserEntry;", "", "internalUid", "", "avatarUrl", "nickname", "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", "getAvatarUrl", "()Ljava/lang/String;", "setAvatarUrl", "(Ljava/lang/String;)V", "getInternalUid", "getNickname", "setNickname", "component1", "component2", "component3", "copy", "equals", "", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class SkipUserEntry {
        private String avatarUrl;
        private final String internalUid;
        private String nickname;

        public static /* synthetic */ SkipUserEntry copy$default(SkipUserEntry skipUserEntry, String str, String str2, String str3, int i, Object obj) {
            if ((i & 1) != 0) {
                str = skipUserEntry.internalUid;
            }
            if ((i & 2) != 0) {
                str2 = skipUserEntry.avatarUrl;
            }
            if ((i & 4) != 0) {
                str3 = skipUserEntry.nickname;
            }
            return skipUserEntry.copy(str, str2, str3);
        }

        /* renamed from: component1, reason: from getter */
        public final String getInternalUid() {
            return this.internalUid;
        }

        /* renamed from: component2, reason: from getter */
        public final String getAvatarUrl() {
            return this.avatarUrl;
        }

        /* renamed from: component3, reason: from getter */
        public final String getNickname() {
            return this.nickname;
        }

        public final SkipUserEntry copy(String internalUid, String avatarUrl, String nickname) {
            Intrinsics.checkNotNullParameter(internalUid, "internalUid");
            Intrinsics.checkNotNullParameter(avatarUrl, "avatarUrl");
            Intrinsics.checkNotNullParameter(nickname, "nickname");
            return new SkipUserEntry(internalUid, avatarUrl, nickname);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof SkipUserEntry)) {
                return false;
            }
            SkipUserEntry skipUserEntry = (SkipUserEntry) other;
            return Intrinsics.areEqual(this.internalUid, skipUserEntry.internalUid) && Intrinsics.areEqual(this.avatarUrl, skipUserEntry.avatarUrl) && Intrinsics.areEqual(this.nickname, skipUserEntry.nickname);
        }

        public int hashCode() {
            return (((this.internalUid.hashCode() * 31) + this.avatarUrl.hashCode()) * 31) + this.nickname.hashCode();
        }

        public String toString() {
            return "SkipUserEntry(internalUid=" + this.internalUid + ", avatarUrl=" + this.avatarUrl + ", nickname=" + this.nickname + ")";
        }

        public SkipUserEntry(String internalUid, String avatarUrl, String nickname) {
            Intrinsics.checkNotNullParameter(internalUid, "internalUid");
            Intrinsics.checkNotNullParameter(avatarUrl, "avatarUrl");
            Intrinsics.checkNotNullParameter(nickname, "nickname");
            this.internalUid = internalUid;
            this.avatarUrl = avatarUrl;
            this.nickname = nickname;
        }

        public /* synthetic */ SkipUserEntry(String str, String str2, String str3, int i, DefaultConstructorMarker defaultConstructorMarker) {
            this(str, (i & 2) != 0 ? "" : str2, (i & 4) != 0 ? "" : str3);
        }

        public final String getInternalUid() {
            return this.internalUid;
        }

        public final String getAvatarUrl() {
            return this.avatarUrl;
        }

        public final void setAvatarUrl(String str) {
            Intrinsics.checkNotNullParameter(str, "<set-?>");
            this.avatarUrl = str;
        }

        public final String getNickname() {
            return this.nickname;
        }

        public final void setNickname(String str) {
            Intrinsics.checkNotNullParameter(str, "<set-?>");
            this.nickname = str;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        ensureLoaded();
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.chad.library.adapter.base.BaseQuickAdapter");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.SkipUsersHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onBindViewHolder") && findMethod.getParameterTypes().length == 2);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.SkipUsersHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* JADX WARN: Removed duplicated region for block: B:18:0x0073 A[ADDED_TO_REGION] */
                /* JADX WARN: Removed duplicated region for block: B:26:0x0091 A[Catch: all -> 0x00cc, TryCatch #0 {all -> 0x00cc, blocks: (B:3:0x0005, B:5:0x0036, B:9:0x0047, B:11:0x0054, B:13:0x0061, B:21:0x0076, B:24:0x0087, B:26:0x0091, B:28:0x0097, B:30:0x00a2, B:32:0x00a8, B:34:0x00b3, B:39:0x00ba), top: B:2:0x0005 }] */
                /* JADX WARN: Removed duplicated region for block: B:28:0x0097 A[Catch: all -> 0x00cc, TryCatch #0 {all -> 0x00cc, blocks: (B:3:0x0005, B:5:0x0036, B:9:0x0047, B:11:0x0054, B:13:0x0061, B:21:0x0076, B:24:0x0087, B:26:0x0091, B:28:0x0097, B:30:0x00a2, B:32:0x00a8, B:34:0x00b3, B:39:0x00ba), top: B:2:0x0005 }] */
                /* JADX WARN: Removed duplicated region for block: B:42:0x0094  */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r11) {
                    /*
                        r10 = this;
                        java.lang.String r0 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r11, r0)
                        java.lang.Object r0 = r11.thisObject     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Object[] r1 = r11.args     // Catch: java.lang.Throwable -> Lcc
                        r2 = 0
                        r1 = r1[r2]     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Object[] r11 = r11.args     // Catch: java.lang.Throwable -> Lcc
                        r3 = 1
                        r11 = r11[r3]     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r4 = "null cannot be cast to non-null type kotlin.Int"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r11, r4)     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Integer r11 = (java.lang.Integer) r11     // Catch: java.lang.Throwable -> Lcc
                        int r11 = r11.intValue()     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Class r4 = r0.getClass()     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r4 = r4.getName()     // Catch: java.lang.Throwable -> Lcc
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r4)     // Catch: java.lang.Throwable -> Lcc
                        r5 = r4
                        java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r6 = "PeopleList"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Lcc
                        r7 = 2
                        r8 = 0
                        boolean r5 = kotlin.text.StringsKt.contains$default(r5, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Lcc
                        if (r5 != 0) goto L46
                        r5 = r4
                        java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r6 = "PeopleGrid"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Lcc
                        boolean r5 = kotlin.text.StringsKt.contains$default(r5, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Lcc
                        if (r5 == 0) goto L44
                        goto L46
                    L44:
                        r5 = r2
                        goto L47
                    L46:
                        r5 = r3
                    L47:
                        r6 = r4
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r9 = "Visitor"
                        java.lang.CharSequence r9 = (java.lang.CharSequence) r9     // Catch: java.lang.Throwable -> Lcc
                        boolean r6 = kotlin.text.StringsKt.contains$default(r6, r9, r2, r7, r8)     // Catch: java.lang.Throwable -> Lcc
                        if (r6 != 0) goto L70
                        r6 = r4
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r9 = "Visited"
                        java.lang.CharSequence r9 = (java.lang.CharSequence) r9     // Catch: java.lang.Throwable -> Lcc
                        boolean r6 = kotlin.text.StringsKt.contains$default(r6, r9, r2, r7, r8)     // Catch: java.lang.Throwable -> Lcc
                        if (r6 != 0) goto L70
                        java.lang.CharSequence r4 = (java.lang.CharSequence) r4     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r6 = "Visit"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Lcc
                        boolean r4 = kotlin.text.StringsKt.contains$default(r4, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Lcc
                        if (r4 == 0) goto L6e
                        goto L70
                    L6e:
                        r4 = r2
                        goto L71
                    L70:
                        r4 = r3
                    L71:
                        if (r5 != 0) goto L76
                        if (r4 != 0) goto L76
                        return
                    L76:
                        java.lang.String r5 = "getItem"
                        java.lang.Object[] r3 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Integer r11 = java.lang.Integer.valueOf(r11)     // Catch: java.lang.Throwable -> Lcc
                        r3[r2] = r11     // Catch: java.lang.Throwable -> Lcc
                        java.lang.Object r11 = de.robv.android.xposed.XposedHelpers.callMethod(r0, r5, r3)     // Catch: java.lang.Throwable -> Lcc
                        if (r11 != 0) goto L87
                        return
                    L87:
                        java.lang.String r0 = "uid"
                        java.lang.Object r0 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Lcc
                        boolean r2 = r0 instanceof java.lang.String     // Catch: java.lang.Throwable -> Lcc
                        if (r2 == 0) goto L94
                        java.lang.String r0 = (java.lang.String) r0     // Catch: java.lang.Throwable -> Lcc
                        goto L95
                    L94:
                        r0 = r8
                    L95:
                        if (r0 != 0) goto Lba
                        java.lang.String r0 = "visitor_uid"
                        java.lang.Object r0 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Lcc
                        boolean r2 = r0 instanceof java.lang.String     // Catch: java.lang.Throwable -> Lcc
                        if (r2 == 0) goto La5
                        java.lang.String r0 = (java.lang.String) r0     // Catch: java.lang.Throwable -> Lcc
                        goto La6
                    La5:
                        r0 = r8
                    La6:
                        if (r0 != 0) goto Lba
                        java.lang.String r0 = "visited_uid"
                        java.lang.Object r11 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Lcc
                        boolean r0 = r11 instanceof java.lang.String     // Catch: java.lang.Throwable -> Lcc
                        if (r0 == 0) goto Lb6
                        r8 = r11
                        java.lang.String r8 = (java.lang.String) r8     // Catch: java.lang.Throwable -> Lcc
                    Lb6:
                        if (r8 != 0) goto Lb9
                        return
                    Lb9:
                        r0 = r8
                    Lba:
                        java.lang.String r11 = "itemView"
                        java.lang.Object r11 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r11)     // Catch: java.lang.Throwable -> Lcc
                        java.lang.String r1 = "null cannot be cast to non-null type android.view.View"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r11, r1)     // Catch: java.lang.Throwable -> Lcc
                        android.view.View r11 = (android.view.View) r11     // Catch: java.lang.Throwable -> Lcc
                        com.bood.hook.SkipUsersHook r1 = com.bood.hook.SkipUsersHook.INSTANCE     // Catch: java.lang.Throwable -> Lcc
                        com.bood.hook.SkipUsersHook.access$applyStrikeThrough(r1, r11, r0, r4)     // Catch: java.lang.Throwable -> Lcc
                    Lcc:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.SkipUsersHook$init$2.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("SkipUsersHook: Hook BaseQuickAdapter成功");
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: Hook BaseQuickAdapter失败: " + th.getMessage());
        }
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.find.viewholder.VisitorViewHolder", lpparam.classLoader);
            if (findClassIfExists == null) {
                findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.find.viewholder.VisitorViewHolder", lpparam.classLoader);
            }
            if (findClassIfExists == null) {
                XposedBridge.log("SkipUsersHook: Hook VisitorViewHolder失败: 类未找到");
            } else {
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(findClassIfExists, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.SkipUsersHook$init$3
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 2);
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.SkipUsersHook$init$4
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Map map;
                        Intrinsics.checkNotNullParameter(param, "param");
                        try {
                            Object obj = param.thisObject;
                            Object obj2 = param.args[0];
                            if (obj2 == null) {
                                return;
                            }
                            Object objectField = XposedHelpers.getObjectField(obj2, "uid");
                            String str = objectField instanceof String ? (String) objectField : null;
                            if (str == null) {
                                return;
                            }
                            map = SkipUsersHook.skipUserMap;
                            if (map.containsKey(str)) {
                                Object objectField2 = XposedHelpers.getObjectField(obj, "b");
                                TextView textView = objectField2 instanceof TextView ? (TextView) objectField2 : null;
                                if (textView == null) {
                                    return;
                                }
                                textView.getPaint().setFlags(textView.getPaint().getFlags() | 16);
                                textView.setTextColor(Color.parseColor("#FF5252"));
                            }
                        } catch (Throwable unused) {
                        }
                    }
                });
                XposedBridge.log("SkipUsersHook: Hook VisitorViewHolder成功");
            }
        } catch (Throwable th2) {
            XposedBridge.log("SkipUsersHook: Hook VisitorViewHolder失败: " + th2.getMessage());
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
            XposedBridge.log("SkipUsersHook: 成功加载 com.soft.blued.ui.user.fragment.UserInfoFragmentNew");
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.SkipUsersHook$init$5
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), SkipUsersHook$init$6.INSTANCE);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.SkipUsersHook$init$7
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.SkipUsersHook$init$8
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    ViewGroup viewGroup;
                    View findViewWithTag;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object callMethod = XposedHelpers.callMethod(param.thisObject, "getActivity", new Object[0]);
                    Activity activity = callMethod instanceof Activity ? (Activity) callMethod : null;
                    if (activity == null || (viewGroup = (ViewGroup) activity.findViewById(android.R.id.content)) == null || (findViewWithTag = viewGroup.findViewWithTag("SkipUserBtn")) == null) {
                        return;
                    }
                    ViewParent parent = findViewWithTag.getParent();
                    ViewGroup viewGroup2 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
                    if (viewGroup2 != null) {
                        viewGroup2.removeView(findViewWithTag);
                    }
                }
            });
        } catch (Throwable th3) {
            XposedBridge.log("SkipUsersHook: 初始化失败: " + th3.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void updateButtonState(TextView button, boolean isInList) {
        if (isInList) {
            button.setTextColor(Color.parseColor("#FF5252"));
            button.setAlpha(1.0f);
        } else {
            button.setTextColor(Color.parseColor("#80FFFFFF"));
            button.setAlpha(0.6f);
        }
    }

    static /* synthetic */ void applyStrikeThrough$default(SkipUsersHook skipUsersHook, View view, String str, boolean z, int i, Object obj) {
        if ((i & 4) != 0) {
            z = false;
        }
        skipUsersHook.applyStrikeThrough(view, str, z);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void applyStrikeThrough(View itemView, String uid, boolean forceStrikethrough) {
        Context context = itemView.getContext();
        boolean containsKey = skipUserMap.containsKey(uid);
        if (containsKey && skipMode == 1 && !forceStrikethrough) {
            itemView.setVisibility(8);
            itemView.setLayoutParams(new AbsListView.LayoutParams(0, 0));
            return;
        }
        itemView.setVisibility(0);
        itemView.setLayoutParams(new AbsListView.LayoutParams(-1, -2));
        String[] strArr = {"name_view", "tv_name", "nickname", "visitor_name"};
        TextView textView = null;
        for (int i = 0; i < 4; i++) {
            int identifier = context.getResources().getIdentifier(strArr[i], "id", context.getPackageName());
            if (identifier != 0 && (textView = (TextView) itemView.findViewById(identifier)) != null) {
                break;
            }
        }
        if (textView == null) {
            textView = findTextViewWithName(itemView);
        }
        if (textView == null) {
            return;
        }
        Map<TextView, Integer> originalNameColors2 = originalNameColors;
        if (!originalNameColors2.containsKey(textView)) {
            Intrinsics.checkNotNullExpressionValue(originalNameColors2, "originalNameColors");
            originalNameColors2.put(textView, Integer.valueOf(textView.getCurrentTextColor()));
        }
        Integer num = originalNameColors2.get(textView);
        int intValue = num != null ? num.intValue() : textView.getCurrentTextColor();
        if (containsKey) {
            textView.getPaint().setFlags(textView.getPaint().getFlags() | 16);
            textView.setTextColor(Color.parseColor("#FF5252"));
        } else {
            textView.getPaint().setFlags(textView.getPaint().getFlags() & (-17));
            textView.setTextColor(intValue);
        }
    }

    private final TextView findTextViewWithName(View view) {
        String str;
        if (view instanceof TextView) {
            try {
                str = ((TextView) view).getResources().getResourceEntryName(((TextView) view).getId());
            } catch (Throwable unused) {
                str = "";
            }
            Intrinsics.checkNotNull(str);
            if (StringsKt.contains((CharSequence) str, (CharSequence) "name", true)) {
                return (TextView) view;
            }
        }
        if (!(view instanceof ViewGroup)) {
            return null;
        }
        ViewGroup viewGroup = (ViewGroup) view;
        int childCount = viewGroup.getChildCount();
        for (int i = 0; i < childCount; i++) {
            View childAt = viewGroup.getChildAt(i);
            Intrinsics.checkNotNullExpressionValue(childAt, "getChildAt(...)");
            TextView findTextViewWithName = findTextViewWithName(childAt);
            if (findTextViewWithName != null) {
                return findTextViewWithName;
            }
        }
        return null;
    }

    private final void ensureLoaded() {
        if (!uidsLoaded && loadUidSet()) {
            uidsLoaded = true;
        }
        if (fullListLoaded || !listLoadStarted.compareAndSet(false, true)) {
            return;
        }
        new Thread(new Runnable() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda9
            @Override // java.lang.Runnable
            public final void run() {
                SkipUsersHook.ensureLoaded$lambda$0();
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void ensureLoaded$lambda$0() {
        SkipUsersHook skipUsersHook = INSTANCE;
        skipUsersHook.loadUidSetWithRetry();
        skipUsersHook.loadSkipListWithRetry();
    }

    private final void loadSkipListWithRetry() {
        Application application;
        for (int i = 0; i < 40 && !fullListLoaded; i++) {
            try {
                application = AndroidAppHelper.currentApplication();
            } catch (Throwable unused) {
                application = null;
            }
            if (application != null) {
                loadSkipList();
                return;
            } else {
                try {
                    Thread.sleep(500L);
                } catch (InterruptedException unused2) {
                    return;
                }
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean attachButtonLeftToCollection(Activity activity, Object fragmentInstance, TextView button) {
        ensureLoaded();
        try {
            Object objectField = XposedHelpers.getObjectField(fragmentInstance, "b");
            ViewGroup viewGroup = objectField instanceof ViewGroup ? (ViewGroup) objectField : null;
            if (viewGroup == null) {
                SkipUsersHook skipUsersHook = this;
                XposedBridge.log("SkipUsersHook: 找不到 fragment root view (field b)");
                return false;
            }
            int identifier = activity.getResources().getIdentifier("cl_collection", "id", activity.getPackageName());
            if (identifier == 0) {
                XposedBridge.log("SkipUsersHook: 找不到 cl_collection 资源ID");
                return false;
            }
            View findViewById = viewGroup.findViewById(identifier);
            if (findViewById == null) {
                SkipUsersHook skipUsersHook2 = this;
                XposedBridge.log("SkipUsersHook: 在 fragment root 中找不到 cl_collection 视图");
                return false;
            }
            ViewParent parent = findViewById.getParent();
            ViewGroup viewGroup2 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
            if (viewGroup2 == null) {
                SkipUsersHook skipUsersHook3 = this;
                XposedBridge.log("SkipUsersHook: cl_collection 没有父容器");
                return false;
            }
            int indexOfChild = viewGroup2.indexOfChild(findViewById);
            if (indexOfChild < 0) {
                XposedBridge.log("SkipUsersHook: cl_collection 不在父容器中");
                return false;
            }
            ViewGroup.LayoutParams layoutParams = findViewById.getLayoutParams();
            LinearLayout linearLayout = new LinearLayout(activity);
            linearLayout.setOrientation(0);
            linearLayout.setGravity(16);
            linearLayout.setLayoutParams(layoutParams);
            viewGroup2.removeViewAt(indexOfChild);
            linearLayout.addView(button);
            linearLayout.addView(findViewById);
            viewGroup2.addView(linearLayout, indexOfChild);
            XposedBridge.log("SkipUsersHook: 成功在 cl_collection 左边注入按钮（LinearLayout 容器方案）");
            return true;
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: attachButtonLeftToCollection 失败: " + th.getMessage());
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void addToSkipList(Context context, String internalUid, String avatarUrl, String nickname) {
        Map<String, SkipUserEntry> map = skipUserMap;
        if (map.containsKey(internalUid)) {
            Toast.makeText(context, "该用户已在跳过列表中", 0).show();
            return;
        }
        map.put(internalUid, new SkipUserEntry(internalUid, avatarUrl, nickname));
        skipUserUids.add(internalUid);
        saveSkipList(context);
        if (!(nickname.length() > 0)) {
            nickname = internalUid;
        }
        Toast.makeText(context, "已添加到跳过列表: " + nickname, 0).show();
        XposedBridge.log("SkipUsersHook: 添加跳过用户: " + internalUid);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void removeFromSkipList(Context context, String uid) {
        skipUserMap.remove(uid);
        skipUserUids.remove(uid);
        saveSkipList(context);
        XposedBridge.log("SkipUsersHook: 移除跳过用户: " + uid);
    }

    public final void showSkipListDialog(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        ensureLoaded();
        Map<String, SkipUserEntry> map = skipUserMap;
        if (map.isEmpty()) {
            Toast.makeText(context, "跳过列表为空", 0).show();
            return;
        }
        final Activity activity = context instanceof Activity ? (Activity) context : null;
        if (activity == null) {
            Toast.makeText(context, "无法打开管理界面", 0).show();
            return;
        }
        Activity activity2 = activity;
        boolean isDarkMode = isDarkMode(activity2);
        final int i = isDarkMode ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert;
        AlertDialog create = new AlertDialog.Builder(activity2, i).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "跳过名单管理", map.size() + " 人已在跳过列表")).setAdapter(new UserSkipAdapter(activity2, CollectionsKt.toList(map.values()), isDarkMode), new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda4
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                SkipUsersHook.showSkipListDialog$lambda$5(activity, dialogInterface, i2);
            }
        }).setPositiveButton("清空全部", new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda5
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                SkipUsersHook.showSkipListDialog$lambda$8(activity, i, dialogInterface, i2);
            }
        }).setNeutralButton("导入/导出", new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda6
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                SkipUsersHook.showSkipListDialog$lambda$9(activity, dialogInterface, i2);
            }
        }).setNegativeButton("关闭", (DialogInterface.OnClickListener) null).create();
        create.show();
        DialogTheme.INSTANCE.style(create);
        Button button = create.getButton(-1);
        if (button != null) {
            button.setTextColor(DialogTheme.DANGER);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSkipListDialog$lambda$5(Activity activity, DialogInterface dialogInterface, int i) {
        INSTANCE.showUserActionDialog(activity, (SkipUserEntry) CollectionsKt.toList(skipUserMap.values()).get(i));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSkipListDialog$lambda$8(final Activity activity, int i, DialogInterface dialogInterface, int i2) {
        Activity activity2 = activity;
        AlertDialog show = new AlertDialog.Builder(activity2, i).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "确认清空", "此操作不可恢复")).setMessage("确定清空所有跳过名单？").setPositiveButton("清空", new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda1
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface2, int i3) {
                SkipUsersHook.showSkipListDialog$lambda$8$lambda$6(activity, dialogInterface2, i3);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show();
        DialogTheme.INSTANCE.style(show);
        Button button = show.getButton(-1);
        if (button != null) {
            button.setTextColor(DialogTheme.DANGER);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSkipListDialog$lambda$8$lambda$6(Activity activity, DialogInterface dialogInterface, int i) {
        Activity activity2 = activity;
        INSTANCE.clearSkipList(activity2);
        Toast.makeText(activity2, "已清空跳过名单", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSkipListDialog$lambda$9(Activity activity, DialogInterface dialogInterface, int i) {
        INSTANCE.showImportExportDialog(activity);
    }

    private final void showUserActionDialog(final Activity activity, final SkipUserEntry entry) {
        final String nickname = entry.getNickname().length() > 0 ? entry.getNickname() : entry.getInternalUid();
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode(activity2) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "操作选项", "选择对该用户的操作")).setItems(new String[]{"移除用户: " + nickname}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda0
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                SkipUsersHook.showUserActionDialog$lambda$10(activity, entry, nickname, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showUserActionDialog$lambda$10(Activity activity, SkipUserEntry entry, String displayName, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(entry, "$entry");
        Intrinsics.checkNotNullParameter(displayName, "$displayName");
        Activity activity2 = activity;
        INSTANCE.removeFromSkipList(activity2, entry.getInternalUid());
        Toast.makeText(activity2, "已移除: " + displayName, 0).show();
    }

    public final void showModeDialog(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        final Activity activity = context instanceof Activity ? (Activity) context : null;
        if (activity == null) {
            return;
        }
        Activity activity2 = activity;
        final String[] strArr = {"仅显示划线标记", "在用户列表中隐藏该用户"};
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode(activity2) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "跳过用户显示方式", "选择跳过用户在列表中的呈现")).setSingleChoiceItems(strArr, getSkipMode(), new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda8
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                SkipUsersHook.showModeDialog$lambda$12(activity, strArr, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showModeDialog$lambda$12(Activity activity, String[] modes, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(modes, "$modes");
        INSTANCE.setSkipMode(i);
        Toast.makeText(activity, "已设置为: " + modes[i] + "，重新进入页面后生效", 0).show();
        dialogInterface.dismiss();
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    private final void showImportExportDialog(final Activity activity) {
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode(activity2) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "导入 / 导出", "便于跨设备迁移跳过列表")).setItems(new String[]{"导出跳过列表", "导入跳过列表"}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.SkipUsersHook$$ExternalSyntheticLambda7
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                SkipUsersHook.showImportExportDialog$lambda$14(activity, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showImportExportDialog$lambda$14(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        if (i == 0) {
            INSTANCE.exportSkipList(activity);
        } else {
            if (i != 1) {
                return;
            }
            INSTANCE.importSkipList(activity);
        }
    }

    private final String getCurrentUserUid() {
        Class<?> cls;
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return null;
            }
            Class<?> loadClass = currentApplication.getClassLoader().loadClass(Config.TargetClasses.USER_INFO);
            Object invoke = loadClass.getDeclaredMethod("getLoginUserInfo", new Class[0]).invoke(loadClass.getDeclaredMethod("getInstance", new Class[0]).invoke(null, new Object[0]), new Object[0]);
            Field declaredField = (invoke == null || (cls = invoke.getClass()) == null) ? null : cls.getDeclaredField("uid");
            if (declaredField != null) {
                declaredField.setAccessible(true);
            }
            Object obj = declaredField != null ? declaredField.get(invoke) : null;
            if (obj instanceof Long) {
                if (((Number) obj).longValue() > 0) {
                    return String.valueOf(((Number) obj).longValue());
                }
                return null;
            }
            if (!(obj instanceof String)) {
                return null;
            }
            if (((CharSequence) obj).length() > 0) {
                return (String) obj;
            }
            return null;
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: 获取当前用户UID失败: " + th.getMessage());
            return null;
        }
    }

    private final void exportSkipList(Activity activity) {
        try {
            ensureLoaded();
            Map<String, SkipUserEntry> map = skipUserMap;
            if (map.isEmpty()) {
                Toast.makeText(activity, "跳过列表为空，无法导出", 0).show();
                return;
            }
            JSONArray jSONArray = new JSONArray();
            for (SkipUserEntry skipUserEntry : map.values()) {
                JSONObject jSONObject = new JSONObject();
                jSONObject.put("internal_uid", skipUserEntry.getInternalUid());
                jSONObject.put("avatar_url", skipUserEntry.getAvatarUrl());
                jSONObject.put("nickname", skipUserEntry.getNickname());
                jSONArray.put(jSONObject);
            }
            String currentUserUid = getCurrentUserUid();
            if (currentUserUid == null) {
                currentUserUid = EnvironmentCompat.MEDIA_UNKNOWN;
            }
            String str = "skip_users_" + currentUserUid + ".json";
            String jSONArray2 = jSONArray.toString(2);
            Intrinsics.checkNotNull(jSONArray2);
            String exportViaFile = exportViaFile(str, jSONArray2);
            if (exportViaFile != null) {
                Toast.makeText(activity, "已导出到 Downloads/" + str, 1).show();
                XposedBridge.log("SkipUsersHook: 导出跳过列表成功: " + exportViaFile);
            }
        } catch (Throwable th) {
            Toast.makeText(activity, "导出失败: " + th.getMessage(), 0).show();
            XposedBridge.log("SkipUsersHook: 导出跳过列表失败: " + th.getMessage());
        }
    }

    private final String exportViaFile(String fileName, String content) {
        try {
            File externalStoragePublicDirectory = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
            if (!externalStoragePublicDirectory.exists()) {
                externalStoragePublicDirectory.mkdirs();
            }
            File file = new File(externalStoragePublicDirectory, fileName);
            if (file.exists()) {
                file.delete();
            }
            File file2 = new File(externalStoragePublicDirectory, fileName);
            FilesKt.writeText$default(file2, content, null, 2, null);
            return file2.getAbsolutePath();
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: File导出失败: " + th.getMessage());
            return null;
        }
    }

    /* JADX WARN: Removed duplicated region for block: B:18:0x0040 A[Catch: all -> 0x00df, TryCatch #0 {all -> 0x00df, blocks: (B:3:0x0001, B:5:0x000d, B:8:0x0015, B:10:0x0021, B:11:0x002e, B:13:0x0034, B:18:0x0040, B:21:0x004f, B:22:0x0063, B:24:0x0069, B:26:0x0077, B:29:0x0093, B:34:0x00d0), top: B:2:0x0001 }] */
    /* JADX WARN: Removed duplicated region for block: B:21:0x004f A[Catch: all -> 0x00df, TryCatch #0 {all -> 0x00df, blocks: (B:3:0x0001, B:5:0x000d, B:8:0x0015, B:10:0x0021, B:11:0x002e, B:13:0x0034, B:18:0x0040, B:21:0x004f, B:22:0x0063, B:24:0x0069, B:26:0x0077, B:29:0x0093, B:34:0x00d0), top: B:2:0x0001 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void importSkipList(final android.app.Activity r10) {
        /*
            Method dump skipped, instructions count: 278
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.SkipUsersHook.importSkipList(android.app.Activity):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean importSkipList$lambda$16(File file) {
        if (!file.isFile()) {
            return false;
        }
        String name = file.getName();
        Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
        if (!StringsKt.startsWith$default(name, "skip_users_", false, 2, (Object) null)) {
            return false;
        }
        String name2 = file.getName();
        Intrinsics.checkNotNullExpressionValue(name2, "getName(...)");
        return StringsKt.endsWith$default(name2, ".json", false, 2, (Object) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void importSkipList$lambda$19(Activity activity, List list, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        SkipUsersHook skipUsersHook = INSTANCE;
        Object obj = list.get(i);
        Intrinsics.checkNotNullExpressionValue(obj, "get(...)");
        skipUsersHook.handleImportFromFile(activity, (File) obj);
    }

    private final void handleImportFromFile(Activity activity, File file) {
        try {
            String name = file.getName();
            XposedBridge.log("SkipUsersHook: 正在导入文件: " + name + ", path=" + file.getAbsolutePath());
            String readText = FilesKt.readText(file, Charsets.UTF_8);
            if (readText.length() == 0) {
                Toast.makeText(activity, "文件内容为空", 0).show();
                return;
            }
            JSONArray jSONArray = new JSONArray(readText);
            int length = jSONArray.length();
            int i = 0;
            for (int i2 = 0; i2 < length; i2++) {
                JSONObject jSONObject = jSONArray.getJSONObject(i2);
                String string = jSONObject.getString("internal_uid");
                Map<String, SkipUserEntry> map = skipUserMap;
                if (!map.containsKey(string)) {
                    String optString = jSONObject.optString("avatar_url", "");
                    String optString2 = jSONObject.optString("nickname", "");
                    Intrinsics.checkNotNull(string);
                    Intrinsics.checkNotNull(optString);
                    Intrinsics.checkNotNull(optString2);
                    map.put(string, new SkipUserEntry(string, optString, optString2));
                    skipUserUids.add(string);
                    i++;
                }
            }
            if (i > 0) {
                saveSkipList(activity);
                Toast.makeText(activity, "从 " + name + " 成功导入 " + i + " 个用户", 0).show();
            } else {
                Toast.makeText(activity, "没有新用户需要导入（可能已全部存在）", 0).show();
            }
        } catch (Throwable th) {
            Toast.makeText(activity, "导入失败: " + th.getMessage(), 0).show();
            XposedBridge.log("SkipUsersHook: 从文件导入失败: " + th.getMessage());
        }
    }

    public final boolean shouldSkipUser(String uid) {
        Intrinsics.checkNotNullParameter(uid, "uid");
        if (!skipEnabled) {
            return false;
        }
        ensureLoaded();
        return skipUserUids.contains(uid) || skipUserMap.containsKey(uid);
    }

    public final void setSkipEnabled(boolean enabled) {
        Application application;
        skipEnabled = enabled;
        try {
            application = AndroidAppHelper.currentApplication();
        } catch (Throwable unused) {
            application = null;
        }
        if (application != null) {
            application.getSharedPreferences(LOCAL_PREFS, 0).edit().putBoolean(KEY_SKIP_ENABLED, enabled).apply();
        }
        XposedBridge.log("SkipUsersHook: 跳过功能已".concat(enabled ? "开启" : "关闭"));
    }

    public final boolean isSkipEnabled() {
        return skipEnabled;
    }

    public final int getSkipMode() {
        return skipMode;
    }

    public final void setSkipMode(int mode) {
        Application application;
        skipMode = mode;
        try {
            application = AndroidAppHelper.currentApplication();
        } catch (Throwable unused) {
            application = null;
        }
        if (application != null) {
            application.getSharedPreferences(LOCAL_PREFS, 0).edit().putInt(KEY_SKIP_MODE, mode).apply();
        }
        XposedBridge.log("SkipUsersHook: 跳过模式设置为: ".concat(mode == 1 ? "隐藏用户" : "仅划线"));
    }

    public final int getSkipListSize() {
        return skipUserMap.size();
    }

    public final Set<String> getSkipList() {
        return CollectionsKt.toSet(skipUserMap.keySet());
    }

    public static /* synthetic */ void clearSkipList$default(SkipUsersHook skipUsersHook, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        skipUsersHook.clearSkipList(context);
    }

    public final void clearSkipList(Context context) {
        Application application;
        skipUserMap.clear();
        skipUserUids.clear();
        if (context == null) {
            try {
                application = AndroidAppHelper.currentApplication();
            } catch (Throwable unused) {
                application = null;
            }
            context = application;
        }
        if (context != null) {
            context.getSharedPreferences(LOCAL_PREFS, 0).edit().remove(KEY_SKIP_LIST).remove(KEY_SKIP_LIST_UIDS).apply();
        }
        XposedBridge.log("SkipUsersHook: 跳过列表已清空");
    }

    private final boolean loadUidSet() {
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return false;
            }
            SharedPreferences sharedPreferences = currentApplication.getSharedPreferences(LOCAL_PREFS, 0);
            skipEnabled = sharedPreferences.getBoolean(KEY_SKIP_ENABLED, false);
            skipMode = sharedPreferences.getInt(KEY_SKIP_MODE, 0);
            String string = sharedPreferences.getString(KEY_SKIP_LIST_UIDS, null);
            if (string != null) {
                List split$default = StringsKt.split$default((CharSequence) string, new String[]{","}, false, 0, 6, (Object) null);
                Set<String> set = skipUserUids;
                ArrayList arrayList = new ArrayList();
                for (Object obj : split$default) {
                    if (((String) obj).length() > 0) {
                        arrayList.add(obj);
                    }
                }
                set.addAll(arrayList);
            }
            XposedBridge.log("SkipUsersHook: 快速加载uid集合，共 " + skipUserUids.size() + " 个uid");
            return true;
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: 加载uid集合失败: " + th.getMessage());
            return false;
        }
    }

    private final void loadUidSetWithRetry() {
        Application application;
        for (int i = 0; i < 40 && !uidsLoaded; i++) {
            try {
                application = AndroidAppHelper.currentApplication();
            } catch (Throwable unused) {
                application = null;
            }
            if (application != null) {
                if (loadUidSet()) {
                    uidsLoaded = true;
                    return;
                }
                return;
            }
            try {
                Thread.sleep(500L);
            } catch (InterruptedException unused2) {
                return;
            }
        }
    }

    private final void loadSkipList() {
        String string;
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return;
            }
            SharedPreferences sharedPreferences = currentApplication.getSharedPreferences(LOCAL_PREFS, 0);
            skipEnabled = sharedPreferences.getBoolean(KEY_SKIP_ENABLED, false);
            skipMode = sharedPreferences.getInt(KEY_SKIP_MODE, 0);
            String string2 = sharedPreferences.getString(KEY_SKIP_LIST, null);
            if (string2 == null && (string = sharedPreferences.getString("skip_users_list", null)) != null) {
                XposedBridge.log("SkipUsersHook: 从旧版本迁移数据");
                sharedPreferences.edit().putString(KEY_SKIP_LIST, string).remove("skip_users_list").apply();
                string2 = string;
            }
            if (string2 != null) {
                JSONArray jSONArray = new JSONArray(string2);
                int length = jSONArray.length();
                for (int i = 0; i < length; i++) {
                    JSONObject jSONObject = jSONArray.getJSONObject(i);
                    String string3 = jSONObject.getString("internal_uid");
                    String optString = jSONObject.optString("avatar_url", "");
                    String optString2 = jSONObject.optString("nickname", "");
                    Map<String, SkipUserEntry> map = skipUserMap;
                    Intrinsics.checkNotNull(string3);
                    Intrinsics.checkNotNull(optString);
                    Intrinsics.checkNotNull(optString2);
                    map.put(string3, new SkipUserEntry(string3, optString, optString2));
                }
                skipUserUids.addAll(skipUserMap.keySet());
            }
            XposedBridge.log("SkipUsersHook: 加载跳过列表，共 " + skipUserMap.size() + " 个用户，功能已" + (skipEnabled ? "开启" : "关闭"));
            fullListLoaded = true;
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: 加载跳过列表失败: " + th.getMessage());
        }
    }

    private final void saveSkipList(Context context) {
        if (!fullListLoaded) {
            XposedBridge.log("SkipUsersHook: 完整列表尚未加载，先同步加载");
            loadSkipList();
            if (!fullListLoaded) {
                XposedBridge.log("SkipUsersHook: 加载失败，跳过保存");
                return;
            }
        }
        try {
            SharedPreferences sharedPreferences = context.getSharedPreferences(LOCAL_PREFS, 0);
            JSONArray jSONArray = new JSONArray();
            for (SkipUserEntry skipUserEntry : skipUserMap.values()) {
                JSONObject jSONObject = new JSONObject();
                jSONObject.put("internal_uid", skipUserEntry.getInternalUid());
                jSONObject.put("avatar_url", skipUserEntry.getAvatarUrl());
                jSONObject.put("nickname", skipUserEntry.getNickname());
                jSONArray.put(jSONObject);
            }
            sharedPreferences.edit().putString(KEY_SKIP_LIST, jSONArray.toString()).putString(KEY_SKIP_LIST_UIDS, CollectionsKt.joinToString$default(skipUserUids, ",", null, null, 0, null, null, 62, null)).apply();
        } catch (Throwable th) {
            XposedBridge.log("SkipUsersHook: 保存跳过列表失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String extractUid(Object fragmentInstance) {
        try {
            Field[] declaredFields = fragmentInstance.getClass().getDeclaredFields();
            Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
            for (Field field : declaredFields) {
                boolean z = true;
                try {
                    field.setAccessible(true);
                    Object obj = field.get(fragmentInstance);
                    if (obj != null) {
                        Object objectField = XposedHelpers.getObjectField(obj, "uid");
                        String obj2 = objectField != null ? objectField.toString() : null;
                        String str = obj2;
                        if (str != null && str.length() != 0) {
                            z = false;
                        }
                        if (!z) {
                            return obj2;
                        }
                    }
                } catch (Throwable unused) {
                }
            }
            Object callMethod = XposedHelpers.callMethod(fragmentInstance, "getArguments", new Object[0]);
            Bundle bundle = callMethod instanceof Bundle ? (Bundle) callMethod : null;
            if (bundle != null) {
                String string = bundle.getString("uid");
                return string == null ? bundle.getString("user_id") : string;
            }
        } catch (Throwable unused2) {
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:40:0x00b5  */
    /* JADX WARN: Removed duplicated region for block: B:45:0x00b7  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final kotlin.Pair<java.lang.String, java.lang.String> extractUserInfo(java.lang.Object r19) {
        /*
            Method dump skipped, instructions count: 235
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.SkipUsersHook.extractUserInfo(java.lang.Object):kotlin.Pair");
    }
}
