package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.AndroidAppHelper;
import android.app.Application;
import android.app.Dialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.TextUtils;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Iterator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import kotlin.Lazy;
import kotlin.LazyKt;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.collections.SetsKt;
import kotlin.concurrent.ThreadsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.DefaultConstructorMarker;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: Ban2Hook.kt */
@Metadata(d1 = {"\u0000\u008a\u0001\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\b\n\u0002\b\u0002\n\u0002\u0010\"\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010!\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010#\n\u0002\u0010\t\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0010\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010 \n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0018\n\u0002\u0010\u0000\n\u0002\b\u000f\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001]B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u001c\u001a\u00020\u001d2\u0006\u0010\u001e\u001a\u00020\u0014H\u0002J \u0010\u001f\u001a\u00020 2\u0006\u0010!\u001a\u00020\"2\u0006\u0010#\u001a\u00020\u00112\u0006\u0010$\u001a\u00020%H\u0002J&\u0010&\u001a\u00020 2\u0006\u0010!\u001a\u00020\"2\f\u0010'\u001a\b\u0012\u0004\u0012\u00020\u00110(2\u0006\u0010$\u001a\u00020%H\u0002J\u001e\u0010)\u001a\b\u0012\u0004\u0012\u00020 0(2\u0006\u0010*\u001a\u00020+2\u0006\u0010,\u001a\u00020\u0004H\u0002J\u0012\u0010-\u001a\u0004\u0018\u00010+2\u0006\u0010.\u001a\u00020 H\u0002J\u001c\u0010/\u001a\u0004\u0018\u00010\u00042\b\u0010.\u001a\u0004\u0018\u00010 2\u0006\u00100\u001a\u00020\u0004H\u0002J\u0012\u00101\u001a\u0004\u0018\u0001022\u0006\u00103\u001a\u00020+H\u0002J\u0010\u00104\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u00107\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u00108\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u00109\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010:\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010;\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010<\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010=\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010>\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010?\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010@\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0002J\u0010\u0010A\u001a\u00020\u001d2\u0006\u00105\u001a\u000206H\u0016J\u0018\u0010B\u001a\u00020\u001d2\u0006\u0010C\u001a\u00020 2\u0006\u0010!\u001a\u00020\"H\u0002J\u0010\u0010D\u001a\u00020%2\u0006\u0010!\u001a\u00020\"H\u0002J\u0010\u0010E\u001a\u00020%2\b\u0010\u001e\u001a\u0004\u0018\u00010\u0004J\b\u0010F\u001a\u00020%H\u0002J\b\u0010G\u001a\u00020%H\u0002J\u0010\u0010H\u001a\u00020\u001d2\u0006\u0010!\u001a\u00020\"H\u0002J\u0010\u0010I\u001a\u00020\u001d2\u0006\u0010\u001e\u001a\u00020\u0014H\u0002J,\u0010J\u001a\u00020\u001d2\u0006\u0010!\u001a\u00020\"2\u0006\u0010\u001e\u001a\u00020\u00142\b\u0010K\u001a\u0004\u0018\u00010\u00042\b\u0010L\u001a\u0004\u0018\u00010\u0004H\u0002J\u0012\u0010M\u001a\u00020\u00042\b\u0010N\u001a\u0004\u0018\u00010OH\u0002J\u0010\u0010P\u001a\u00020\u001d2\u0006\u0010!\u001a\u00020\"H\u0002J\u0018\u0010Q\u001a\u00020\u001d2\u0006\u0010.\u001a\u00020 2\u0006\u0010R\u001a\u00020\u0006H\u0002J\u0018\u0010S\u001a\u00020\u001d2\u0006\u0010\u001e\u001a\u00020\u00142\u0006\u0010T\u001a\u00020\u000eH\u0002J\b\u0010U\u001a\u00020\u001dH\u0002J\u0010\u0010V\u001a\u00020%2\u0006\u0010W\u001a\u00020\u0014H\u0002J\u0010\u0010X\u001a\u00020\u001d2\u0006\u0010!\u001a\u00020\"H\u0002J\u0010\u0010Y\u001a\u00020\u001d2\u0006\u0010Z\u001a\u00020\u0004H\u0002J\u0012\u0010[\u001a\u00020\u001d2\b\u0010\\\u001a\u0004\u0018\u000102H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\b\u001a\b\u0012\u0004\u0012\u00020\u00040\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\n\u001a\b\u0012\u0004\u0012\u00020\u00040\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\f\u001a\b\u0012\u0004\u0012\u00020\u00040\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u0010\u0010\r\u001a\u0004\u0018\u00010\u000eX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\u000f\u001a\b\u0012\u0004\u0012\u00020\u00110\u0010X\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\u0012\u001a\b\u0012\u0004\u0012\u00020\u00140\u0013X\u0082\u0004¢\u0006\u0002\n\u0000R\u001b\u0010\u0015\u001a\u00020\u00168BX\u0082\u0084\u0002¢\u0006\f\n\u0004\b\u0019\u0010\u001a\u001a\u0004\b\u0017\u0010\u0018R\u0014\u0010\u001b\u001a\b\u0012\u0004\u0012\u00020\u00140\u0013X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006^"}, d2 = {"Lcom/bood/hook/Ban2Hook;", "Lcom/bood/hook/BaseHook;", "()V", "KEY_DELETED_USERS", "", "MAX_INTERCEPTED_UIDS", "", "PREFS_NAME", "SERVER_TRIGGER_CLASSES", "", "SERVER_TRIGGER_METHODS", "TAG", "USER_MANUAL_TRIGGER_CLASSES", "appClassLoader", "Ljava/lang/ClassLoader;", "deletedUsers", "", "Lcom/bood/hook/Ban2Hook$DeletedUser;", "interceptedUids", "", "", "mainHandler", "Landroid/os/Handler;", "getMainHandler", "()Landroid/os/Handler;", "mainHandler$delegate", "Lkotlin/Lazy;", "notifiedUids", "clearIntercepted", "", "uid", "createDeletedUserItem", "Landroid/view/View;", "context", "Landroid/content/Context;", "user", "dark", "", "createDeletedUsersListView", "users", "", "findAllViewsByTag", "root", "Landroid/view/ViewGroup;", "tag", "findTabContainer", "view", "findTextInView", "targetText", "findTextViewInGroup", "Landroid/widget/TextView;", "group", "hookBottomMessageLongPress", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookChatDBImpl", "hookChatManagerDelete", "hookChatRelationDataListenerManager", "hookDeleteSessionPackage", "hookDeletedUsersTab", "hookMsgChattingFragment", "hookMsgFragmentHint", "hookMsgPresenter", "hookSessionDataManager", "hookSessionRelationModel", "init", "injectTabToMessagePage", "rootView", "isDarkMode", "isDeletedUser", "isNoDisappearEnabled", "isServerTriggered", "loadPersistedUsers", "markIntercepted", "openChatForUser", "nickName", "avatarUrl", "parsePairInfo", "obj", "", "persistUsers", "printViewHierarchy", "depth", "processDeletedUser", "classLoader", "refreshDeletedUsersTab", "shouldIntercept", "sessionId", "showDeletedUsersDialog", "showNotification", "text", "updateDeletedTabBadge", "tab", "DeletedUser", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class Ban2Hook implements BaseHook {
    private static final String KEY_DELETED_USERS = "deleted_users";
    private static final int MAX_INTERCEPTED_UIDS = 200;
    private static final String PREFS_NAME = "llhook_ban2";
    private static final String TAG = "【别想玩消失】";
    private static ClassLoader appClassLoader;
    public static final Ban2Hook INSTANCE = new Ban2Hook();
    private static final List<DeletedUser> deletedUsers = new ArrayList();
    private static final Set<Long> notifiedUids = new LinkedHashSet();
    private static final Set<Long> interceptedUids = new LinkedHashSet();
    private static final Set<String> SERVER_TRIGGER_CLASSES = SetsKt.setOf((Object[]) new String[]{"com.blued.android.module.chat.model.SessionRelationModel", "com.blued.android.module.chat.manager.ChatRelationDataManager", "com.blued.android.module.chat.manager.SessionDataManager", "com.blued.android.chat.core.pack.DeleteSessionPackage", "com.blued.android.chat.grpc"});
    private static final Set<String> SERVER_TRIGGER_METHODS = SetsKt.setOf((Object[]) new String[]{"updateRelationData", "deleteSessionAndChattingWithSetting", "onDeleteSessions", "onReceive"});
    private static final Set<String> USER_MANUAL_TRIGGER_CLASSES = SetsKt.setOf((Object[]) new String[]{"com.blued.android.module.chat.ui.fragment.MsgFragment", "com.blued.android.module.chat.ui.fragment.MsgMinimizedChatsFragment", "com.blued.android.module.chat.ui.presenter.MsgPresenter", "com.blued.android.module.chat.ui.adapter", "com.blued.android.module.chat.ui.viewholder", "android.view.View$OnClickListener", "android.app.Activity", "androidx.fragment.app.Fragment"});

    /* renamed from: mainHandler$delegate, reason: from kotlin metadata */
    private static final Lazy mainHandler = LazyKt.lazy(new Function0<Handler>() { // from class: com.bood.hook.Ban2Hook$mainHandler$2
        /* JADX WARN: Can't rename method to resolve collision */
        @Override // kotlin.jvm.functions.Function0
        public final Handler invoke() {
            return new Handler(Looper.getMainLooper());
        }
    });

    private Ban2Hook() {
    }

    /* compiled from: Ban2Hook.kt */
    @Metadata(d1 = {"\u0000(\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0010\u000b\n\u0002\b\u0017\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B9\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\n\b\u0002\u0010\u0004\u001a\u0004\u0018\u00010\u0005\u0012\n\b\u0002\u0010\u0006\u001a\u0004\u0018\u00010\u0005\u0012\b\b\u0002\u0010\u0007\u001a\u00020\u0003\u0012\b\b\u0002\u0010\b\u001a\u00020\t¢\u0006\u0002\u0010\nJ\t\u0010\u0018\u001a\u00020\u0003HÆ\u0003J\u000b\u0010\u0019\u001a\u0004\u0018\u00010\u0005HÆ\u0003J\u000b\u0010\u001a\u001a\u0004\u0018\u00010\u0005HÆ\u0003J\t\u0010\u001b\u001a\u00020\u0003HÆ\u0003J\t\u0010\u001c\u001a\u00020\tHÆ\u0003J?\u0010\u001d\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\n\b\u0002\u0010\u0004\u001a\u0004\u0018\u00010\u00052\n\b\u0002\u0010\u0006\u001a\u0004\u0018\u00010\u00052\b\b\u0002\u0010\u0007\u001a\u00020\u00032\b\b\u0002\u0010\b\u001a\u00020\tHÆ\u0001J\u0013\u0010\u001e\u001a\u00020\t2\b\u0010\u001f\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010 \u001a\u00020!HÖ\u0001J\t\u0010\"\u001a\u00020\u0005HÖ\u0001R\u001c\u0010\u0006\u001a\u0004\u0018\u00010\u0005X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u000b\u0010\f\"\u0004\b\r\u0010\u000eR\u001c\u0010\u0004\u001a\u0004\u0018\u00010\u0005X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u000f\u0010\f\"\u0004\b\u0010\u0010\u000eR\u001a\u0010\b\u001a\u00020\tX\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u0011\u0010\u0012\"\u0004\b\u0013\u0010\u0014R\u0011\u0010\u0007\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0015\u0010\u0016R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0017\u0010\u0016¨\u0006#"}, d2 = {"Lcom/bood/hook/Ban2Hook$DeletedUser;", "", "uid", "", "nickName", "", "avatarUrl", "timestamp", "read", "", "(JLjava/lang/String;Ljava/lang/String;JZ)V", "getAvatarUrl", "()Ljava/lang/String;", "setAvatarUrl", "(Ljava/lang/String;)V", "getNickName", "setNickName", "getRead", "()Z", "setRead", "(Z)V", "getTimestamp", "()J", "getUid", "component1", "component2", "component3", "component4", "component5", "copy", "equals", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class DeletedUser {
        private String avatarUrl;
        private String nickName;
        private boolean read;
        private final long timestamp;
        private final long uid;

        /* renamed from: component1, reason: from getter */
        public final long getUid() {
            return this.uid;
        }

        /* renamed from: component2, reason: from getter */
        public final String getNickName() {
            return this.nickName;
        }

        /* renamed from: component3, reason: from getter */
        public final String getAvatarUrl() {
            return this.avatarUrl;
        }

        /* renamed from: component4, reason: from getter */
        public final long getTimestamp() {
            return this.timestamp;
        }

        /* renamed from: component5, reason: from getter */
        public final boolean getRead() {
            return this.read;
        }

        public final DeletedUser copy(long uid, String nickName, String avatarUrl, long timestamp, boolean read) {
            return new DeletedUser(uid, nickName, avatarUrl, timestamp, read);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof DeletedUser)) {
                return false;
            }
            DeletedUser deletedUser = (DeletedUser) other;
            return this.uid == deletedUser.uid && Intrinsics.areEqual(this.nickName, deletedUser.nickName) && Intrinsics.areEqual(this.avatarUrl, deletedUser.avatarUrl) && this.timestamp == deletedUser.timestamp && this.read == deletedUser.read;
        }

        public int hashCode() {
            int hashCode = Long.hashCode(this.uid) * 31;
            String str = this.nickName;
            int hashCode2 = (hashCode + (str == null ? 0 : str.hashCode())) * 31;
            String str2 = this.avatarUrl;
            return ((((hashCode2 + (str2 != null ? str2.hashCode() : 0)) * 31) + Long.hashCode(this.timestamp)) * 31) + Boolean.hashCode(this.read);
        }

        public String toString() {
            return "DeletedUser(uid=" + this.uid + ", nickName=" + this.nickName + ", avatarUrl=" + this.avatarUrl + ", timestamp=" + this.timestamp + ", read=" + this.read + ")";
        }

        public DeletedUser(long j, String str, String str2, long j2, boolean z) {
            this.uid = j;
            this.nickName = str;
            this.avatarUrl = str2;
            this.timestamp = j2;
            this.read = z;
        }

        public final long getUid() {
            return this.uid;
        }

        public final String getNickName() {
            return this.nickName;
        }

        public final void setNickName(String str) {
            this.nickName = str;
        }

        public final String getAvatarUrl() {
            return this.avatarUrl;
        }

        public final void setAvatarUrl(String str) {
            this.avatarUrl = str;
        }

        public /* synthetic */ DeletedUser(long j, String str, String str2, long j2, boolean z, int i, DefaultConstructorMarker defaultConstructorMarker) {
            this(j, (i & 2) != 0 ? null : str, (i & 4) != 0 ? null : str2, (i & 8) != 0 ? System.currentTimeMillis() : j2, (i & 16) != 0 ? false : z);
        }

        public final long getTimestamp() {
            return this.timestamp;
        }

        public final boolean getRead() {
            return this.read;
        }

        public final void setRead(boolean z) {
            this.read = z;
        }
    }

    public final boolean isDeletedUser(String uid) {
        Long longOrNull;
        String str = uid;
        boolean z = true;
        if ((str == null || str.length() == 0) || (longOrNull = StringsKt.toLongOrNull(uid)) == null) {
            return false;
        }
        long longValue = longOrNull.longValue();
        Set<Long> set = notifiedUids;
        synchronized (set) {
            if (set.contains(Long.valueOf(longValue))) {
                return true;
            }
            Unit unit = Unit.INSTANCE;
            List<DeletedUser> list = deletedUsers;
            synchronized (list) {
                List<DeletedUser> list2 = list;
                if (!(list2 instanceof Collection) || !list2.isEmpty()) {
                    Iterator<T> it = list2.iterator();
                    while (it.hasNext()) {
                        if (((DeletedUser) it.next()).getUid() == longValue) {
                            break;
                        }
                    }
                }
                z = false;
            }
            return z;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void loadPersistedUsers(Context context) {
        synchronized (deletedUsers) {
            if (!r1.isEmpty()) {
                return;
            }
            String string = context.getSharedPreferences(PREFS_NAME, 0).getString(KEY_DELETED_USERS, null);
            if (string == null) {
                return;
            }
            Intrinsics.checkNotNull(string);
            try {
                JSONArray jSONArray = new JSONArray(string);
                int length = jSONArray.length();
                for (int i = 0; i < length; i++) {
                    JSONObject jSONObject = jSONArray.getJSONObject(i);
                    long optLong = jSONObject.optLong("uid", -1L);
                    if (optLong != -1) {
                        deletedUsers.add(new DeletedUser(optLong, jSONObject.optString("nickName", null), jSONObject.optString("avatarUrl", null), jSONObject.optLong("timestamp", System.currentTimeMillis()), jSONObject.optBoolean("read", true)));
                        notifiedUids.add(Long.valueOf(optLong));
                    }
                }
            } catch (Throwable unused) {
            }
            Unit unit = Unit.INSTANCE;
        }
    }

    private final void persistUsers(Context context) {
        try {
            SharedPreferences sharedPreferences = context.getSharedPreferences(PREFS_NAME, 0);
            JSONArray jSONArray = new JSONArray();
            List<DeletedUser> list = deletedUsers;
            synchronized (list) {
                for (DeletedUser deletedUser : list) {
                    JSONObject jSONObject = new JSONObject();
                    jSONObject.put("uid", deletedUser.getUid());
                    jSONObject.putOpt("nickName", deletedUser.getNickName());
                    jSONObject.putOpt("avatarUrl", deletedUser.getAvatarUrl());
                    jSONObject.put("timestamp", deletedUser.getTimestamp());
                    jSONObject.put("read", deletedUser.getRead());
                    jSONArray.put(jSONObject);
                }
                Unit unit = Unit.INSTANCE;
            }
            sharedPreferences.edit().putString(KEY_DELETED_USERS, jSONArray.toString()).apply();
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isServerTriggered() {
        StackTraceElement[] stackTrace = Thread.currentThread().getStackTrace();
        Intrinsics.checkNotNull(stackTrace);
        boolean z = false;
        for (StackTraceElement stackTraceElement : stackTrace) {
            for (String str : USER_MANUAL_TRIGGER_CLASSES) {
                String className = stackTraceElement.getClassName();
                Intrinsics.checkNotNullExpressionValue(className, "getClassName(...)");
                if (StringsKt.startsWith$default(className, str, false, 2, (Object) null)) {
                    return false;
                }
            }
            Iterator<String> it = SERVER_TRIGGER_CLASSES.iterator();
            while (true) {
                if (!it.hasNext()) {
                    break;
                }
                String next = it.next();
                String className2 = stackTraceElement.getClassName();
                Intrinsics.checkNotNullExpressionValue(className2, "getClassName(...)");
                if (StringsKt.startsWith$default(className2, next, false, 2, (Object) null)) {
                    z = true;
                    break;
                }
            }
            Iterator<String> it2 = SERVER_TRIGGER_METHODS.iterator();
            while (true) {
                if (it2.hasNext()) {
                    if (Intrinsics.areEqual(stackTraceElement.getMethodName(), it2.next())) {
                        z = true;
                        break;
                    }
                }
            }
        }
        return z;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean shouldIntercept(long sessionId) {
        Set<Long> set = interceptedUids;
        synchronized (set) {
            if (set.contains(Long.valueOf(sessionId))) {
                return true;
            }
            Unit unit = Unit.INSTANCE;
            return isServerTriggered();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void markIntercepted(long uid) {
        if (uid == -1) {
            return;
        }
        Set<Long> set = interceptedUids;
        synchronized (set) {
            if (set.size() >= 200) {
                set.removeAll(CollectionsKt.take(set, (set.size() - 200) + 50));
            }
            set.add(Long.valueOf(uid));
        }
    }

    private final void clearIntercepted(long uid) {
        Set<Long> set = interceptedUids;
        synchronized (set) {
            set.remove(Long.valueOf(uid));
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        appClassLoader = lpparam.classLoader;
        hookSessionRelationModel(lpparam);
        hookSessionDataManager(lpparam);
        hookChatRelationDataListenerManager(lpparam);
        hookMsgPresenter(lpparam);
        hookMsgChattingFragment(lpparam);
        hookChatManagerDelete(lpparam);
        hookChatDBImpl(lpparam);
        hookDeleteSessionPackage(lpparam);
        hookMsgFragmentHint(lpparam);
        hookDeletedUsersTab(lpparam);
        hookBottomMessageLongPress(lpparam);
        XposedBridge.log("【别想玩消失】 初始化完成");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isNoDisappearEnabled() {
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            SharedPreferences sharedPreferences = currentApplication != null ? currentApplication.getSharedPreferences("llhook_blued_local_v2", 0) : null;
            if (sharedPreferences != null && sharedPreferences.contains("switch_no_disappear")) {
                return sharedPreferences.getBoolean("switch_no_disappear", false);
            }
        } catch (Throwable unused) {
        }
        return Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null);
    }

    private final void hookSessionRelationModel(final XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("com.blued.android.module.chat.model.SessionRelationModel", lpparam.classLoader), "getDelete", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookSessionRelationModel$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean isNoDisappearEnabled;
                    final long j;
                    Set set;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        isNoDisappearEnabled = Ban2Hook.INSTANCE.isNoDisappearEnabled();
                        if (isNoDisappearEnabled) {
                            Object result = param.getResult();
                            Integer num = result instanceof Integer ? (Integer) result : null;
                            if ((num != null ? num.intValue() : 0) == 1) {
                                param.setResult(0);
                                try {
                                    j = XposedHelpers.getLongField(param.thisObject, "uid");
                                } catch (Throwable unused) {
                                    j = -1;
                                }
                                Ban2Hook.INSTANCE.markIntercepted(j);
                                if (j != -1) {
                                    set = Ban2Hook.notifiedUids;
                                    if (set.contains(Long.valueOf(j))) {
                                        return;
                                    }
                                }
                                final ClassLoader classLoader = lpparam.classLoader;
                                ThreadsKt.thread$default(true, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.Ban2Hook$hookSessionRelationModel$1$afterHookedMethod$1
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
                                            Ban2Hook ban2Hook = Ban2Hook.INSTANCE;
                                            long j2 = j;
                                            ClassLoader classLoaderRef = classLoader;
                                            Intrinsics.checkNotNullExpressionValue(classLoaderRef, "$classLoaderRef");
                                            ban2Hook.processDeletedUser(j2, classLoaderRef);
                                        } catch (Throwable th) {
                                            XposedBridge.log("【别想玩消失】 异步处理删除用户失败: " + th.getMessage());
                                        }
                                    }
                                }, 30, null);
                            }
                        }
                    } catch (Throwable th) {
                        XposedBridge.log("【别想玩消失】 getDelete Hook异常: " + th.getMessage());
                    }
                }
            });
            XposedBridge.log("【别想玩消失】 Hook SessionRelationModel.getDelete 成功");
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook SessionRelationModel.getDelete 失败：" + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Can't wrap try/catch for region: R(10:(2:53|54)|(8:56|57|58|(4:60|(5:64|65|(2:67|(4:69|70|(2:72|73)|63))|77|(0))|62|63)|80|(0)|62|63)|83|57|58|(0)|80|(0)|62|63) */
    /* JADX WARN: Code restructure failed: missing block: B:41:0x00ec, code lost:
    
        r2 = r7.toString();
     */
    /* JADX WARN: Removed duplicated region for block: B:23:0x007f A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:60:0x0045 A[Catch: all -> 0x0048, TRY_LEAVE, TryCatch #3 {all -> 0x0048, blocks: (B:58:0x003b, B:60:0x0045), top: B:57:0x003b }] */
    /* JADX WARN: Removed duplicated region for block: B:64:0x004b A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:69:0x005b A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void processDeletedUser(final long r12, java.lang.ClassLoader r14) {
        /*
            Method dump skipped, instructions count: 306
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook.processDeletedUser(long, java.lang.ClassLoader):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:25:0x0042 A[Catch: all -> 0x0112, TryCatch #0 {, blocks: (B:6:0x0009, B:7:0x0010, B:9:0x0017, B:16:0x002d, B:18:0x0031, B:20:0x0036, B:25:0x0042, B:26:0x0045, B:28:0x004a, B:33:0x0056, B:34:0x0078, B:69:0x005a), top: B:5:0x0009, outer: #1 }] */
    /* JADX WARN: Removed duplicated region for block: B:33:0x0056 A[Catch: all -> 0x0112, TryCatch #0 {, blocks: (B:6:0x0009, B:7:0x0010, B:9:0x0017, B:16:0x002d, B:18:0x0031, B:20:0x0036, B:25:0x0042, B:26:0x0045, B:28:0x004a, B:33:0x0056, B:34:0x0078, B:69:0x005a), top: B:5:0x0009, outer: #1 }] */
    /* JADX WARN: Removed duplicated region for block: B:56:0x00a3 A[Catch: all -> 0x0115, TryCatch #1 {all -> 0x0115, blocks: (B:3:0x0006, B:4:0x0008, B:35:0x007a, B:38:0x0081, B:39:0x0083, B:42:0x008b, B:46:0x008e, B:47:0x008f, B:49:0x0090, B:51:0x0097, B:56:0x00a3, B:57:0x00b9, B:76:0x0113, B:77:0x0114, B:6:0x0009, B:7:0x0010, B:9:0x0017, B:16:0x002d, B:18:0x0031, B:20:0x0036, B:25:0x0042, B:26:0x0045, B:28:0x004a, B:33:0x0056, B:34:0x0078, B:69:0x005a, B:41:0x0084), top: B:2:0x0006, inners: #0, #3 }] */
    /* JADX WARN: Removed duplicated region for block: B:64:0x00b7  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static final void processDeletedUser$lambda$11(long r18, java.lang.String r20, java.lang.String r21) {
        /*
            Method dump skipped, instructions count: 302
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook.processDeletedUser$lambda$11(long, java.lang.String, java.lang.String):void");
    }

    private final void hookSessionDataManager(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("com.blued.android.module.chat.manager.SessionDataManager", lpparam.classLoader), "deleteSessionAndChattingWithSetting", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookSessionDataManager$1
                /* JADX WARN: Removed duplicated region for block: B:67:0x0093 A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:73:? A[LOOP:0: B:51:0x0061->B:73:?, LOOP_END, SYNTHETIC] */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r12) {
                    /*
                        Method dump skipped, instructions count: 350
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookSessionDataManager$1.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("【别想玩消失】 Hook SessionDataManager.deleteSessionAndChattingWithSetting 成功");
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook SessionDataManager 失败：" + th);
        }
    }

    private final void hookChatRelationDataListenerManager(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("com.blued.android.module.chat.manager.ChatRelationDataListenerManager", lpparam.classLoader), "onDeleteSessions", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1
                /* JADX WARN: Code restructure failed: missing block: B:14:0x0039, code lost:
                
                    if (r3 == null) goto L14;
                 */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r14) {
                    /*
                        r13 = this;
                        java.lang.String r0 = "【别想玩消失】 拦截 onDeleteSessions()通知："
                        java.lang.String r1 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r14, r1)
                        com.bood.hook.Ban2Hook r1 = com.bood.hook.Ban2Hook.INSTANCE     // Catch: java.lang.Throwable -> L87
                        boolean r1 = com.bood.hook.Ban2Hook.access$isNoDisappearEnabled(r1)     // Catch: java.lang.Throwable -> L87
                        if (r1 != 0) goto L11
                        return
                    L11:
                        r1 = 0
                        r2 = 0
                        java.lang.Object[] r3 = r14.args     // Catch: java.lang.Throwable -> L3e
                        r3 = r3[r1]     // Catch: java.lang.Throwable -> L3e
                        boolean r4 = r3 instanceof java.util.List     // Catch: java.lang.Throwable -> L3e
                        if (r4 == 0) goto L1e
                        java.util.List r3 = (java.util.List) r3     // Catch: java.lang.Throwable -> L3e
                        goto L1f
                    L1e:
                        r3 = r2
                    L1f:
                        if (r3 == 0) goto L3b
                        r4 = r3
                        java.lang.Iterable r4 = (java.lang.Iterable) r4     // Catch: java.lang.Throwable -> L3e
                        java.lang.String r3 = ", "
                        r5 = r3
                        java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> L3e
                        r6 = 0
                        r7 = 0
                        r8 = 0
                        r9 = 0
                        com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1 r3 = new kotlin.jvm.functions.Function1<java.lang.Object, java.lang.CharSequence>() { // from class: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1
                            static {
                                /*
                                    com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1 r0 = new com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1
                                    r0.<init>()
                                    
                                    // error: 0x0005: SPUT (r0 I:com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1) com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1.INSTANCE com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1
                                    return
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1.<clinit>():void");
                            }

                            {
                                /*
                                    r1 = this;
                                    r0 = 1
                                    r1.<init>(r0)
                                    return
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1.<init>():void");
                            }

                            /* JADX WARN: Can't rename method to resolve collision */
                            @Override // kotlin.jvm.functions.Function1
                            public final java.lang.CharSequence invoke(java.lang.Object r2) {
                                /*
                                    r1 = this;
                                    com.bood.hook.Ban2Hook r0 = com.bood.hook.Ban2Hook.INSTANCE
                                    java.lang.String r2 = com.bood.hook.Ban2Hook.access$parsePairInfo(r0, r2)
                                    java.lang.CharSequence r2 = (java.lang.CharSequence) r2
                                    return r2
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1.invoke(java.lang.Object):java.lang.CharSequence");
                            }

                            @Override // kotlin.jvm.functions.Function1
                            public /* bridge */ /* synthetic */ java.lang.CharSequence invoke(java.lang.Object r1) {
                                /*
                                    r0 = this;
                                    java.lang.CharSequence r1 = r0.invoke(r1)
                                    return r1
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1$beforeHookedMethod$sessionInfo$1.invoke(java.lang.Object):java.lang.Object");
                            }
                        }     // Catch: java.lang.Throwable -> L3e
                        r10 = r3
                        kotlin.jvm.functions.Function1 r10 = (kotlin.jvm.functions.Function1) r10     // Catch: java.lang.Throwable -> L3e
                        r11 = 30
                        r12 = 0
                        java.lang.String r3 = kotlin.collections.CollectionsKt.joinToString$default(r4, r5, r6, r7, r8, r9, r10, r11, r12)     // Catch: java.lang.Throwable -> L3e
                        if (r3 != 0) goto L41
                    L3b:
                        java.lang.String r3 = "null"
                        goto L41
                    L3e:
                        java.lang.String r3 = "解析失败"
                    L41:
                        java.lang.StringBuilder r4 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> L87
                        r4.<init>(r0)     // Catch: java.lang.Throwable -> L87
                        java.lang.StringBuilder r0 = r4.append(r3)     // Catch: java.lang.Throwable -> L87
                        java.lang.String r0 = r0.toString()     // Catch: java.lang.Throwable -> L87
                        de.robv.android.xposed.XposedBridge.log(r0)     // Catch: java.lang.Throwable -> L87
                        java.lang.Object[] r0 = r14.args     // Catch: java.lang.Throwable -> L83
                        r0 = r0[r1]     // Catch: java.lang.Throwable -> L83
                        boolean r1 = r0 instanceof java.util.List     // Catch: java.lang.Throwable -> L83
                        if (r1 == 0) goto L5c
                        java.util.List r0 = (java.util.List) r0     // Catch: java.lang.Throwable -> L83
                        goto L5d
                    L5c:
                        r0 = r2
                    L5d:
                        if (r0 == 0) goto L83
                        java.lang.Iterable r0 = (java.lang.Iterable) r0     // Catch: java.lang.Throwable -> L83
                        java.util.Iterator r0 = r0.iterator()     // Catch: java.lang.Throwable -> L83
                    L65:
                        boolean r1 = r0.hasNext()     // Catch: java.lang.Throwable -> L83
                        if (r1 == 0) goto L83
                        java.lang.Object r1 = r0.next()     // Catch: java.lang.Throwable -> L83
                        r3 = -1
                        java.lang.String r5 = "second"
                        long r5 = de.robv.android.xposed.XposedHelpers.getLongField(r1, r5)     // Catch: java.lang.Throwable -> L78
                        goto L79
                    L78:
                        r5 = r3
                    L79:
                        int r1 = (r5 > r3 ? 1 : (r5 == r3 ? 0 : -1))
                        if (r1 == 0) goto L65
                        com.bood.hook.Ban2Hook r1 = com.bood.hook.Ban2Hook.INSTANCE     // Catch: java.lang.Throwable -> L83
                        com.bood.hook.Ban2Hook.access$markIntercepted(r1, r5)     // Catch: java.lang.Throwable -> L83
                        goto L65
                    L83:
                        r14.setResult(r2)     // Catch: java.lang.Throwable -> L87
                        goto L9f
                    L87:
                        r14 = move-exception
                        java.lang.String r14 = r14.getMessage()
                        java.lang.StringBuilder r0 = new java.lang.StringBuilder
                        java.lang.String r1 = "【别想玩消失】 ChatRelationDataListenerManager Hook异常: "
                        r0.<init>(r1)
                        java.lang.StringBuilder r14 = r0.append(r14)
                        java.lang.String r14 = r14.toString()
                        de.robv.android.xposed.XposedBridge.log(r14)
                    L9f:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatRelationDataListenerManager$1.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("【别想玩消失】 Hook ChatRelationDataListenerManager.onDeleteSessions 成功");
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook ChatRelationDataListenerManager 失败：" + th);
        }
    }

    private final void hookMsgPresenter(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("com.soft.blued.ui.msg.presenter.MsgPresenter", lpparam.classLoader), "onDeleteSessions", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgPresenter$1
                /* JADX WARN: Code restructure failed: missing block: B:14:0x003c, code lost:
                
                    if (r2 == null) goto L14;
                 */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r15) {
                    /*
                        r14 = this;
                        java.lang.String r0 = "【别想玩消失】 拦截 MsgPresenter.onDeleteSessions()："
                        java.lang.String r1 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r15, r1)
                        com.bood.hook.Config r1 = com.bood.hook.Config.INSTANCE     // Catch: java.lang.Throwable -> L8a
                        java.lang.String r2 = "switch_no_disappear"
                        r3 = 2
                        r4 = 0
                        boolean r1 = com.bood.hook.Config.isFeatureEnabled$default(r1, r2, r4, r3, r4)     // Catch: java.lang.Throwable -> L8a
                        if (r1 != 0) goto L15
                        return
                    L15:
                        r1 = 0
                        java.lang.Object[] r2 = r15.args     // Catch: java.lang.Throwable -> L41
                        r2 = r2[r1]     // Catch: java.lang.Throwable -> L41
                        boolean r3 = r2 instanceof java.util.List     // Catch: java.lang.Throwable -> L41
                        if (r3 == 0) goto L21
                        java.util.List r2 = (java.util.List) r2     // Catch: java.lang.Throwable -> L41
                        goto L22
                    L21:
                        r2 = r4
                    L22:
                        if (r2 == 0) goto L3e
                        r5 = r2
                        java.lang.Iterable r5 = (java.lang.Iterable) r5     // Catch: java.lang.Throwable -> L41
                        java.lang.String r2 = ", "
                        r6 = r2
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> L41
                        r7 = 0
                        r8 = 0
                        r9 = 0
                        r10 = 0
                        com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1 r2 = new kotlin.jvm.functions.Function1<java.lang.Object, java.lang.CharSequence>() { // from class: com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1
                            static {
                                /*
                                    com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1 r0 = new com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1
                                    r0.<init>()
                                    
                                    // error: 0x0005: SPUT (r0 I:com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1) com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1.INSTANCE com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1
                                    return
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1.<clinit>():void");
                            }

                            {
                                /*
                                    r1 = this;
                                    r0 = 1
                                    r1.<init>(r0)
                                    return
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1.<init>():void");
                            }

                            /* JADX WARN: Can't rename method to resolve collision */
                            @Override // kotlin.jvm.functions.Function1
                            public final java.lang.CharSequence invoke(java.lang.Object r2) {
                                /*
                                    r1 = this;
                                    com.bood.hook.Ban2Hook r0 = com.bood.hook.Ban2Hook.INSTANCE
                                    java.lang.String r2 = com.bood.hook.Ban2Hook.access$parsePairInfo(r0, r2)
                                    java.lang.CharSequence r2 = (java.lang.CharSequence) r2
                                    return r2
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1.invoke(java.lang.Object):java.lang.CharSequence");
                            }

                            @Override // kotlin.jvm.functions.Function1
                            public /* bridge */ /* synthetic */ java.lang.CharSequence invoke(java.lang.Object r1) {
                                /*
                                    r0 = this;
                                    java.lang.CharSequence r1 = r0.invoke(r1)
                                    return r1
                                */
                                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgPresenter$1$beforeHookedMethod$sessionInfo$1.invoke(java.lang.Object):java.lang.Object");
                            }
                        }     // Catch: java.lang.Throwable -> L41
                        r11 = r2
                        kotlin.jvm.functions.Function1 r11 = (kotlin.jvm.functions.Function1) r11     // Catch: java.lang.Throwable -> L41
                        r12 = 30
                        r13 = 0
                        java.lang.String r2 = kotlin.collections.CollectionsKt.joinToString$default(r5, r6, r7, r8, r9, r10, r11, r12, r13)     // Catch: java.lang.Throwable -> L41
                        if (r2 != 0) goto L44
                    L3e:
                        java.lang.String r2 = "null"
                        goto L44
                    L41:
                        java.lang.String r2 = "解析失败"
                    L44:
                        java.lang.StringBuilder r3 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> L8a
                        r3.<init>(r0)     // Catch: java.lang.Throwable -> L8a
                        java.lang.StringBuilder r0 = r3.append(r2)     // Catch: java.lang.Throwable -> L8a
                        java.lang.String r0 = r0.toString()     // Catch: java.lang.Throwable -> L8a
                        de.robv.android.xposed.XposedBridge.log(r0)     // Catch: java.lang.Throwable -> L8a
                        java.lang.Object[] r0 = r15.args     // Catch: java.lang.Throwable -> L86
                        r0 = r0[r1]     // Catch: java.lang.Throwable -> L86
                        boolean r1 = r0 instanceof java.util.List     // Catch: java.lang.Throwable -> L86
                        if (r1 == 0) goto L5f
                        java.util.List r0 = (java.util.List) r0     // Catch: java.lang.Throwable -> L86
                        goto L60
                    L5f:
                        r0 = r4
                    L60:
                        if (r0 == 0) goto L86
                        java.lang.Iterable r0 = (java.lang.Iterable) r0     // Catch: java.lang.Throwable -> L86
                        java.util.Iterator r0 = r0.iterator()     // Catch: java.lang.Throwable -> L86
                    L68:
                        boolean r1 = r0.hasNext()     // Catch: java.lang.Throwable -> L86
                        if (r1 == 0) goto L86
                        java.lang.Object r1 = r0.next()     // Catch: java.lang.Throwable -> L86
                        r2 = -1
                        java.lang.String r5 = "second"
                        long r5 = de.robv.android.xposed.XposedHelpers.getLongField(r1, r5)     // Catch: java.lang.Throwable -> L7b
                        goto L7c
                    L7b:
                        r5 = r2
                    L7c:
                        int r1 = (r5 > r2 ? 1 : (r5 == r2 ? 0 : -1))
                        if (r1 == 0) goto L68
                        com.bood.hook.Ban2Hook r1 = com.bood.hook.Ban2Hook.INSTANCE     // Catch: java.lang.Throwable -> L86
                        com.bood.hook.Ban2Hook.access$markIntercepted(r1, r5)     // Catch: java.lang.Throwable -> L86
                        goto L68
                    L86:
                        r15.setResult(r4)     // Catch: java.lang.Throwable -> L8a
                        goto La2
                    L8a:
                        r15 = move-exception
                        java.lang.String r15 = r15.getMessage()
                        java.lang.StringBuilder r0 = new java.lang.StringBuilder
                        java.lang.String r1 = "【别想玩消失】 MsgPresenter Hook异常: "
                        r0.<init>(r1)
                        java.lang.StringBuilder r15 = r0.append(r15)
                        java.lang.String r15 = r15.toString()
                        de.robv.android.xposed.XposedBridge.log(r15)
                    La2:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgPresenter$1.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("【别想玩消失】 Hook MsgPresenter.onDeleteSessions 成功");
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook MsgPresenter.onDeleteSessions 失败：" + th);
        }
    }

    private final void hookMsgChattingFragment(XC_LoadPackage.LoadPackageParam lpparam) {
        Class findClassIfExists;
        Class findClassIfExists2;
        String[] strArr = {Config.TargetClasses.MSG_CHATTING_FRAGMENT, "com.soft.blued.p1095ui.msg.MsgChattingFragment"};
        for (int i = 0; i < 2; i++) {
            String str = strArr[i];
            try {
                findClassIfExists2 = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
            } catch (Throwable th) {
                XposedBridge.log("【别想玩消失】 Hook MsgChattingFragment 失败 (" + str + ")：" + th);
            }
            if (findClassIfExists2 != null) {
                XposedBridge.hookAllMethods(findClassIfExists2, "mo107700j", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgChattingFragment$1
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                            XposedBridge.log("【别想玩消失】 拦截聊天窗口遮挡弹窗 (mo107700j)");
                            param.setResult((Object) null);
                        }
                    }
                });
                XposedBridge.log("【别想玩消失】 Hook MsgChattingFragment.mo107700j 成功 (" + str + ")");
                break;
            }
            continue;
        }
        String[] strArr2 = {"com.blued.android.module.common.widget.dialog.CommonAlertDialog", "com.blued.android.module.live_china.same.tip.CommonAlertDialog"};
        for (int i2 = 0; i2 < 2; i2++) {
            String str2 = strArr2[i2];
            try {
                findClassIfExists = XposedHelpers.findClassIfExists(str2, lpparam.classLoader);
            } catch (Throwable th2) {
                XposedBridge.log("【别想玩消失】 Hook CommonAlertDialog 失败 (" + str2 + ")：" + th2);
            }
            if (findClassIfExists != null) {
                XposedBridge.hookAllMethods(findClassIfExists, "m26256a", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgChattingFragment$2
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Object result;
                        boolean z;
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null) && (result = param.getResult()) != null) {
                            Object[] args = param.args;
                            Intrinsics.checkNotNullExpressionValue(args, "args");
                            int length = args.length;
                            int i3 = 0;
                            while (true) {
                                if (i3 >= length) {
                                    z = false;
                                    break;
                                }
                                Object obj = args[i3];
                                if (obj instanceof String) {
                                    z = true;
                                    if (StringsKt.contains((CharSequence) obj, (CharSequence) "已被封禁", true)) {
                                        break;
                                    }
                                }
                                i3++;
                            }
                            if (z) {
                                XposedBridge.log("【别想玩消失】 拦截封禁弹窗 (CommonAlertDialog.m26256a)");
                                try {
                                    result.getClass().getMethod("dismiss", new Class[0]).invoke(result, new Object[0]);
                                } catch (Throwable unused) {
                                }
                                param.setResult((Object) null);
                            }
                        }
                    }
                });
                XposedBridge.log("【别想玩消失】 Hook CommonAlertDialog.m26256a 成功 (" + str2 + ")");
            } else {
                continue;
            }
        }
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("android.app.Dialog", lpparam.classLoader), "show", new Ban2Hook$hookMsgChattingFragment$3());
            XposedBridge.log("【别想玩消失】 Hook Dialog.show 终极兜底 成功");
        } catch (Throwable th3) {
            XposedBridge.log("【别想玩消失】 Hook Dialog.show 失败：" + th3);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String findTextInView(View view, String targetText) {
        String str;
        if (view == null) {
            return null;
        }
        if (view instanceof TextView) {
            CharSequence text = ((TextView) view).getText();
            if (text == null || (str = text.toString()) == null) {
                str = "";
            }
            if (StringsKt.contains((CharSequence) str, (CharSequence) targetText, true)) {
                return str;
            }
        }
        if (view instanceof ViewGroup) {
            ViewGroup viewGroup = (ViewGroup) view;
            int childCount = viewGroup.getChildCount();
            for (int i = 0; i < childCount; i++) {
                String findTextInView = findTextInView(viewGroup.getChildAt(i), targetText);
                if (findTextInView != null) {
                    return findTextInView;
                }
            }
        }
        return null;
    }

    private final void hookChatManagerDelete(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClass = XposedHelpers.findClass(Config.TargetClasses.CHAT_MANAGER, lpparam.classLoader);
            XposedBridge.hookAllMethods(findClass, "deleteSession", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    short shortValue;
                    boolean shouldIntercept;
                    String str;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                        Object obj = param.args[0];
                        Short sh = obj instanceof Short ? (Short) obj : null;
                        if (sh == null || (shortValue = sh.shortValue()) != 2) {
                            return;
                        }
                        Object obj2 = param.args[1];
                        Long l = obj2 instanceof Long ? (Long) obj2 : null;
                        if (l != null) {
                            long longValue = l.longValue();
                            shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                            if (shouldIntercept) {
                                try {
                                    str = "sessionType=" + ((int) shortValue) + ", sessionId=" + longValue + ", deleteChat=" + param.args[2];
                                } catch (Throwable unused) {
                                    str = "解析失败";
                                }
                                XposedBridge.log("【别想玩消失】 拦截 ChatManager.deleteSession（服务端触发）：" + str);
                                Ban2Hook.INSTANCE.showNotification("阻止删除会话：" + str);
                                param.setResult((Object) null);
                            }
                        }
                    }
                }
            });
            XposedBridge.hookAllMethods(findClass, "deleteSessions", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$2
                /* JADX WARN: Removed duplicated region for block: B:34:0x006a A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:57:? A[LOOP:0: B:17:0x0036->B:57:?, LOOP_END, SYNTHETIC] */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r10) {
                    /*
                        Method dump skipped, instructions count: 230
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookChatManagerDelete$2.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.hookAllMethods(findClass, "deleteAllSession", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$3
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Object obj;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                        try {
                            obj = param.args[0];
                        } catch (Throwable unused) {
                            obj = "?";
                        }
                        XposedBridge.log("【别想玩消失】 拦截 ChatManager.deleteAllSession：deleteChat=" + obj);
                        Ban2Hook.INSTANCE.showNotification("阻止删除所有会话");
                        param.setResult((Object) null);
                    }
                }
            });
            XposedBridge.hookAllMethods(findClass, "deleteChatting", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$4
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    int intValue;
                    boolean shouldIntercept;
                    String str;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                        Object obj = param.args[0];
                        Integer num = obj instanceof Integer ? (Integer) obj : null;
                        if (num == null || (intValue = num.intValue()) != 2) {
                            return;
                        }
                        Object obj2 = param.args[1];
                        Long l = obj2 instanceof Long ? (Long) obj2 : null;
                        if (l != null) {
                            long longValue = l.longValue();
                            shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                            if (shouldIntercept) {
                                try {
                                    str = "sessionType=" + intValue + ", sessionId=" + longValue;
                                } catch (Throwable unused) {
                                    str = "解析失败";
                                }
                                XposedBridge.log("【别想玩消失】 拦截 ChatManager.deleteChatting（服务端触发）：" + str);
                                Ban2Hook.INSTANCE.showNotification("阻止删除聊天记录：" + str);
                                param.setResult((Object) null);
                            }
                        }
                    }
                }
            });
            XposedBridge.hookAllMethods(findClass, "deleteLocalChatting", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$5
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    int intValue;
                    boolean shouldIntercept;
                    String str;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                        Object obj = param.args[0];
                        Integer num = obj instanceof Integer ? (Integer) obj : null;
                        if (num == null || (intValue = num.intValue()) != 2) {
                            return;
                        }
                        Object obj2 = param.args[1];
                        Long l = obj2 instanceof Long ? (Long) obj2 : null;
                        if (l != null) {
                            long longValue = l.longValue();
                            shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                            if (shouldIntercept) {
                                try {
                                    str = "sessionType=" + intValue + ", sessionId=" + longValue;
                                } catch (Throwable unused) {
                                    str = "解析失败";
                                }
                                XposedBridge.log("【别想玩消失】 拦截 ChatManager.deleteLocalChatting（服务端触发）：" + str);
                                param.setResult((Object) null);
                            }
                        }
                    }
                }
            });
            XposedBridge.hookAllMethods(findClass, "deleteSessionAndChattingWithSetting", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$6
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    String str;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                        try {
                            int length = param.args.length;
                            if (length == 1) {
                                Object obj = param.args[0];
                                List list = obj instanceof List ? (List) obj : null;
                                if (list == null || (str = CollectionsKt.joinToString$default(list, ", ", null, null, 0, null, new Function1<Object, CharSequence>() { // from class: com.bood.hook.Ban2Hook$hookChatManagerDelete$6$beforeHookedMethod$info$1
                                    /* JADX WARN: Can't rename method to resolve collision */
                                    @Override // kotlin.jvm.functions.Function1
                                    public final CharSequence invoke(Object obj2) {
                                        String parsePairInfo;
                                        parsePairInfo = Ban2Hook.INSTANCE.parsePairInfo(obj2);
                                        return parsePairInfo;
                                    }
                                }, 30, null)) == null) {
                                    str = "List";
                                }
                            } else if (length == 2) {
                                Object obj2 = param.args[0];
                                Short sh = obj2 instanceof Short ? (Short) obj2 : null;
                                if (sh == null) {
                                    return;
                                }
                                short shortValue = sh.shortValue();
                                Object obj3 = param.args[1];
                                if (shortValue != 2) {
                                    return;
                                } else {
                                    str = "sessionType=" + ((int) shortValue) + ", sessionId=" + obj3;
                                }
                            } else {
                                str = Arrays.toString(param.args);
                                Intrinsics.checkNotNullExpressionValue(str, "toString(...)");
                            }
                        } catch (Throwable unused) {
                            str = "解析失败";
                        }
                        XposedBridge.log("【别想玩消失】 拦截 ChatManager.deleteSessionAndChattingWithSetting：" + str);
                        Ban2Hook.INSTANCE.showNotification("阻止删除会话+聊天记录：" + str);
                        param.setResult((Object) null);
                    }
                }
            });
            XposedBridge.log("【别想玩消失】 Hook ChatManager 所有删除方法 成功");
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook ChatManager 失败：" + th);
        }
    }

    private final void hookChatDBImpl(XC_LoadPackage.LoadPackageParam lpparam) {
        String[] strArr = {"com.blued.android.chat.ChatDBImpl", "com.blued.android.chat.grpc.db.DBOper", "com.blued.android.chat.db.DBOper"};
        for (int i = 0; i < 3; i++) {
            String str = strArr[i];
            try {
                Class findClassIfExists = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
                if (findClassIfExists != null) {
                    int modifiers = findClassIfExists.getModifiers();
                    if (!Modifier.isAbstract(modifiers) && !Modifier.isInterface(modifiers)) {
                        XposedBridge.hookAllMethods(findClassIfExists, "deleteSessionAndChattingForOne", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatDBImpl$1
                            protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                                int intValue;
                                boolean shouldIntercept;
                                String str2;
                                Intrinsics.checkNotNullParameter(param, "param");
                                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                    Object obj = param.args[0];
                                    Integer num = obj instanceof Integer ? (Integer) obj : null;
                                    if (num == null || (intValue = num.intValue()) != 2) {
                                        return;
                                    }
                                    Object obj2 = param.args[1];
                                    Long l = obj2 instanceof Long ? (Long) obj2 : null;
                                    if (l != null) {
                                        long longValue = l.longValue();
                                        shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                                        if (shouldIntercept) {
                                            try {
                                                str2 = "sessionType=" + intValue + ", sessionId=" + longValue;
                                            } catch (Throwable unused) {
                                                str2 = "解析失败";
                                            }
                                            XposedBridge.log("【别想玩消失】 拦截 ChatDBImpl.deleteSessionAndChattingForOne（服务端触发）：" + str2);
                                            param.setResult((Object) null);
                                        }
                                    }
                                }
                            }
                        });
                        XposedBridge.hookAllMethods(findClassIfExists, "deleteChattingForOne", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatDBImpl$2
                            protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                                int intValue;
                                boolean shouldIntercept;
                                String str2;
                                Intrinsics.checkNotNullParameter(param, "param");
                                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                    Object obj = param.args[0];
                                    Integer num = obj instanceof Integer ? (Integer) obj : null;
                                    if (num == null || (intValue = num.intValue()) != 2) {
                                        return;
                                    }
                                    Object obj2 = param.args[1];
                                    Long l = obj2 instanceof Long ? (Long) obj2 : null;
                                    if (l != null) {
                                        long longValue = l.longValue();
                                        shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                                        if (shouldIntercept) {
                                            try {
                                                str2 = "sessionType=" + intValue + ", sessionId=" + longValue;
                                            } catch (Throwable unused) {
                                                str2 = "解析失败";
                                            }
                                            XposedBridge.log("【别想玩消失】 拦截 ChatDBImpl.deleteChattingForOne（服务端触发）：" + str2);
                                            param.setResult((Object) null);
                                        }
                                    }
                                }
                            }
                        });
                        XposedBridge.hookAllMethods(findClassIfExists, "deleteSessionForOne", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookChatDBImpl$3
                            protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                                int intValue;
                                boolean shouldIntercept;
                                String str2;
                                Intrinsics.checkNotNullParameter(param, "param");
                                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                    Object obj = param.args[0];
                                    Integer num = obj instanceof Integer ? (Integer) obj : null;
                                    if (num == null || (intValue = num.intValue()) != 2) {
                                        return;
                                    }
                                    Object obj2 = param.args[1];
                                    Long l = obj2 instanceof Long ? (Long) obj2 : null;
                                    if (l != null) {
                                        long longValue = l.longValue();
                                        shouldIntercept = Ban2Hook.INSTANCE.shouldIntercept(longValue);
                                        if (shouldIntercept) {
                                            try {
                                                str2 = "sessionType=" + intValue + ", sessionId=" + longValue;
                                            } catch (Throwable unused) {
                                                str2 = "解析失败";
                                            }
                                            XposedBridge.log("【别想玩消失】 拦截 ChatDBImpl.deleteSessionForOne（服务端触发）：" + str2);
                                            param.setResult((Object) null);
                                        }
                                    }
                                }
                            }
                        });
                        XposedBridge.log("【别想玩消失】 Hook ChatDBImpl 成功 (" + str + ")");
                    }
                    XposedBridge.log("【别想玩消失】 跳过抽象类/接口 (" + str + ")");
                }
            } catch (Throwable th) {
                XposedBridge.log("【别想玩消失】 Hook ChatDBImpl 失败 (" + str + ")：" + th);
            }
        }
    }

    private final void hookDeleteSessionPackage(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.chat.core.pack.DeleteSessionPackage", lpparam.classLoader);
            if (findClassIfExists != null) {
                XposedBridge.hookAllConstructors(findClassIfExists, new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookDeleteSessionPackage$1
                    /* JADX WARN: Code restructure failed: missing block: B:9:0x001a, code lost:
                    
                        if (r5 == null) goto L9;
                     */
                    /*
                        Code decompiled incorrectly, please refer to instructions dump.
                        To view partially-correct add '--show-bad-code' argument
                    */
                    protected void afterHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r5) {
                        /*
                            r4 = this;
                            java.lang.String r0 = "param"
                            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r5, r0)
                            com.bood.hook.Config r0 = com.bood.hook.Config.INSTANCE
                            r1 = 0
                            r2 = 2
                            java.lang.String r3 = "switch_no_disappear"
                            boolean r0 = com.bood.hook.Config.isFeatureEnabled$default(r0, r3, r1, r2, r1)
                            if (r0 != 0) goto L12
                            return
                        L12:
                            java.lang.Object r5 = r5.thisObject     // Catch: java.lang.Throwable -> L1f
                            if (r5 == 0) goto L1c
                            java.lang.String r5 = r5.toString()     // Catch: java.lang.Throwable -> L1f
                            if (r5 != 0) goto L22
                        L1c:
                            java.lang.String r5 = "null"
                            goto L22
                        L1f:
                            java.lang.String r5 = "解析失败"
                        L22:
                            java.lang.StringBuilder r0 = new java.lang.StringBuilder
                            java.lang.String r1 = "【别想玩消失】 检测到 DeleteSessionPackage："
                            r0.<init>(r1)
                            java.lang.StringBuilder r5 = r0.append(r5)
                            java.lang.String r5 = r5.toString()
                            de.robv.android.xposed.XposedBridge.log(r5)
                            return
                        */
                        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookDeleteSessionPackage$1.afterHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                    }
                });
                XposedBridge.log("【别想玩消失】 Hook DeleteSessionPackage 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Hook DeleteSessionPackage 失败：" + th);
        }
    }

    private final void hookMsgFragmentHint(XC_LoadPackage.LoadPackageParam lpparam) {
        String[] strArr = {"com.soft.blued.ui.msg.MsgFragment_MVP", "com.soft.blued.p1095ui.msg.MsgFragment_MVP", "com.soft.blued.ui.msg.MsgMinimizedChatsFragment_MVP", "com.soft.blued.p1095ui.msg.MsgMinimizedChatsFragment_MVP"};
        for (int i = 0; i < 4; i++) {
            String str = strArr[i];
            try {
                Class findClassIfExists = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
                if (findClassIfExists != null) {
                    XposedBridge.hookAllMethods(findClassIfExists, "mo21622a", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$1
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                try {
                                    Object obj = param.args[1];
                                    if (Intrinsics.areEqual(obj instanceof String ? (String) obj : null, "showDeletedMsgHint")) {
                                        XposedBridge.log("【别想玩消失】 拦截MVP事件：showDeletedMsgHint");
                                        Ban2Hook.INSTANCE.showNotification("已拦截风险账号提示");
                                        param.setResult((Object) null);
                                    }
                                } catch (Throwable th) {
                                    XposedBridge.log("【别想玩消失】 拦截MVP事件异常：" + th.getMessage());
                                }
                            }
                        }
                    });
                    XposedBridge.log("【别想玩消失】 Hook " + str + " 成功");
                }
            } catch (Throwable th) {
                XposedBridge.log("【别想玩消失】 Hook " + str + " 失败：" + th);
            }
        }
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.blued.android.framework.view.TranslationAnimHintView", lpparam.classLoader);
            if (findClassIfExists2 != null) {
                for (final String str2 : SetsKt.mutableSetOf("a", "b", "c", "setData", "showHint", "setText", "setContent")) {
                    try {
                        XposedBridge.hookAllMethods(findClassIfExists2, str2, new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$2
                            protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                                Field field;
                                String obj;
                                Intrinsics.checkNotNullParameter(param, "param");
                                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                    try {
                                        Object[] args = param.args;
                                        Intrinsics.checkNotNullExpressionValue(args, "args");
                                        for (String str3 : args) {
                                            if (str3 != null) {
                                                if (str3 instanceof CharSequence) {
                                                    obj = str3.toString();
                                                } else if (str3 instanceof String) {
                                                    obj = str3;
                                                } else {
                                                    Class<?> cls = str3.getClass();
                                                    try {
                                                        try {
                                                            field = cls.getDeclaredField("b");
                                                        } catch (Throwable unused) {
                                                            field = cls.getDeclaredField("f27009b");
                                                        }
                                                    } catch (Throwable unused2) {
                                                        field = null;
                                                    }
                                                    if (field != null) {
                                                        field.setAccessible(true);
                                                        Object obj2 = field.get(str3);
                                                        CharSequence charSequence = obj2 instanceof CharSequence ? (CharSequence) obj2 : null;
                                                        if (charSequence == null || (obj = charSequence.toString()) == null) {
                                                            obj = "";
                                                        }
                                                    } else {
                                                        obj = str3.toString();
                                                    }
                                                }
                                                if (StringsKt.contains$default((CharSequence) obj, (CharSequence) "风险账号", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) obj, (CharSequence) "会话已清除", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) obj, (CharSequence) "被处理为", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) obj, (CharSequence) "会话已清除", false, 2, (Object) null)) {
                                                    XposedBridge.log("【别想玩消失】 拦截底部风险账号提示(" + str2 + ")：" + obj);
                                                    Ban2Hook.INSTANCE.showNotification("已拦截风险账号提示条");
                                                    param.setResult((Object) null);
                                                    return;
                                                }
                                            }
                                        }
                                    } catch (Throwable unused3) {
                                    }
                                }
                            }
                        });
                        XposedBridge.log("【别想玩消失】 Hook TranslationAnimHintView." + str2 + " 成功");
                    } catch (Throwable unused) {
                    }
                }
                XposedBridge.hookAllMethods(findClassIfExists2, "show", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$3
                    /* JADX WARN: Code restructure failed: missing block: B:20:0x005b, code lost:
                    
                        r1.add(r8);
                     */
                    /* JADX WARN: Removed duplicated region for block: B:50:0x00c9 A[SYNTHETIC] */
                    /* JADX WARN: Removed duplicated region for block: B:58:? A[LOOP:2: B:40:0x009b->B:58:?, LOOP_END, SYNTHETIC] */
                    /*
                        Code decompiled incorrectly, please refer to instructions dump.
                        To view partially-correct add '--show-bad-code' argument
                    */
                    protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r13) {
                        /*
                            Method dump skipped, instructions count: 234
                            To view this dump add '--comments-level debug' option
                        */
                        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook$hookMsgFragmentHint$3.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                    }
                });
                XposedBridge.log("【别想玩消失】 Hook TranslationAnimHintView.show 兜底 成功");
            }
        } catch (Throwable th2) {
            XposedBridge.log("【别想玩消失】 Hook TranslationAnimHintView 兜底 失败：" + th2);
        }
        String[] strArr2 = {"com.soft.blued.ui.msg.MsgFragment", "com.soft.blued.p1095ui.msg.MsgFragment", "com.soft.blued.ui.msg.MsgMinimizedChatsFragment", "com.soft.blued.p1095ui.msg.MsgMinimizedChatsFragment"};
        for (int i2 = 0; i2 < 4; i2++) {
            final String str3 = strArr2[i2];
            try {
                final Class findClassIfExists3 = XposedHelpers.findClassIfExists(str3, lpparam.classLoader);
                if (findClassIfExists3 != null) {
                    XposedBridge.hookAllMethods(findClassIfExists3, "m107819c", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$4
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                XposedBridge.log("【别想玩消失】 拦截 " + str3 + ".m107819c() 风险提示");
                                param.setResult((Object) null);
                            }
                        }
                    });
                    XposedBridge.hookAllMethods(findClassIfExists3, "onActivityCreated", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$5
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                try {
                                    Field declaredField = findClassIfExists3.getDeclaredField("f107784b");
                                    declaredField.setAccessible(true);
                                    if (declaredField.getBoolean(param.thisObject)) {
                                        declaredField.setBoolean(param.thisObject, false);
                                        XposedBridge.log("【别想玩消失】 强制清除 " + str3 + ".f107784b 标志（true→false）");
                                    }
                                } catch (Throwable unused2) {
                                }
                            }
                        }
                    });
                    XposedBridge.hookAllMethods(findClassIfExists3, "onCreate", new XC_MethodHook() { // from class: com.bood.hook.Ban2Hook$hookMsgFragmentHint$6
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_no_disappear", null, 2, null)) {
                                try {
                                    Field declaredField = findClassIfExists3.getDeclaredField("f107784b");
                                    declaredField.setAccessible(true);
                                    declaredField.setBoolean(param.thisObject, false);
                                } catch (Throwable unused2) {
                                }
                            }
                        }
                    });
                    XposedBridge.log("【别想玩消失】 Hook " + str3 + ".m107819c 成功");
                }
            } catch (Throwable th3) {
                XposedBridge.log("【别想玩消失】 Hook " + str3 + ".m107819c 失败：" + th3);
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r7v5, types: [java.lang.String] */
    /* JADX WARN: Type inference failed for: r7v8 */
    /* JADX WARN: Type inference failed for: r7v9 */
    public final String parsePairInfo(Object obj) {
        if (obj == 0) {
            return "null";
        }
        try {
            try {
                return "[type=" + XposedHelpers.getObjectField(obj, "first") + ", id=" + XposedHelpers.getObjectField(obj, "second") + "]";
            } catch (Throwable unused) {
                Field[] declaredFields = obj.getClass().getDeclaredFields();
                if (declaredFields.length >= 2) {
                    declaredFields[0].setAccessible(true);
                    declaredFields[1].setAccessible(true);
                    obj = "[" + declaredFields[0].get(obj) + ", " + declaredFields[1].get(obj) + "]";
                } else {
                    obj = obj.toString();
                }
                return obj;
            }
        } catch (Throwable unused2) {
            return obj.toString();
        }
    }

    private final void hookBottomMessageLongPress(XC_LoadPackage.LoadPackageParam lpparam) {
        Class findClassIfExists;
        String[] strArr = {"com.soft.blued.p1095ui.home.HomeActivity", "com.soft.blued.ui.home.HomeActivity"};
        for (int i = 0; i < 2; i++) {
            String str = strArr[i];
            try {
                findClassIfExists = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
            } catch (Throwable th) {
                XposedBridge.log("【别想玩消失】 Hook HomeActivity 失败 (" + str + ")：" + th);
            }
            if (findClassIfExists != null) {
                XposedBridge.hookAllMethods(findClassIfExists, "onCreate", new Ban2Hook$hookBottomMessageLongPress$1(str));
                XposedBridge.log("【别想玩消失】 Hook HomeActivity.onCreate 成功 (" + str + ")");
                return;
            }
            continue;
        }
    }

    private final void hookDeletedUsersTab(XC_LoadPackage.LoadPackageParam lpparam) {
        Class findClassIfExists;
        String[] strArr = {"com.soft.blued.ui.msg.MessagePageFragment", "com.soft.blued.p1095ui.msg.MessagePageFragment"};
        for (int i = 0; i < 2; i++) {
            String str = strArr[i];
            try {
                findClassIfExists = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
            } catch (Throwable th) {
                XposedBridge.log("【别想玩消失】 Hook MessagePageFragment 失败 (" + str + ")：" + th);
            }
            if (findClassIfExists != null) {
                XposedBridge.hookAllMethods(findClassIfExists, "onViewCreated", new Ban2Hook$hookDeletedUsersTab$1());
                XposedBridge.log("【别想玩消失】 Hook MessagePageFragment.onViewCreated 成功 (" + str + ")");
            } else {
                continue;
            }
        }
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.blued.android.module.common.view.TitleTopNavigationView", lpparam.classLoader);
            if (findClassIfExists2 != null) {
                XposedBridge.hookAllMethods(findClassIfExists2, "onAttachedToWindow", new Ban2Hook$hookDeletedUsersTab$2());
                XposedBridge.log("【别想玩消失】 Hook TitleTopNavigationView.onAttachedToWindow 成功（备用方案）");
            }
        } catch (Throwable th2) {
            XposedBridge.log("【别想玩消失】 Hook TitleTopNavigationView 失败：" + th2);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:10:0x0027 A[RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:12:0x0028 A[Catch: all -> 0x01d8, TryCatch #1 {all -> 0x01d8, blocks: (B:2:0x0000, B:4:0x0013, B:6:0x001b, B:8:0x0021, B:12:0x0028, B:14:0x0040, B:17:0x004a, B:19:0x0059, B:26:0x0051, B:24:0x0066, B:29:0x0069, B:32:0x0072, B:35:0x007c, B:37:0x008b, B:39:0x00a2, B:45:0x00b6, B:47:0x00ce, B:49:0x00fe, B:50:0x0111, B:51:0x0113, B:54:0x0118, B:57:0x011d, B:58:0x0137, B:59:0x013e, B:62:0x0152, B:65:0x0155, B:67:0x0169, B:70:0x0170, B:71:0x0173, B:73:0x0185, B:76:0x018c, B:77:0x018f, B:79:0x01a1, B:82:0x01a8, B:83:0x01ab, B:87:0x01d6, B:88:0x01d7, B:89:0x0106, B:91:0x010a, B:92:0x00d3, B:97:0x0083, B:94:0x00af, B:53:0x0114), top: B:1:0x0000, inners: #0 }] */
    /* JADX WARN: Removed duplicated region for block: B:8:0x0021 A[Catch: all -> 0x01d8, TryCatch #1 {all -> 0x01d8, blocks: (B:2:0x0000, B:4:0x0013, B:6:0x001b, B:8:0x0021, B:12:0x0028, B:14:0x0040, B:17:0x004a, B:19:0x0059, B:26:0x0051, B:24:0x0066, B:29:0x0069, B:32:0x0072, B:35:0x007c, B:37:0x008b, B:39:0x00a2, B:45:0x00b6, B:47:0x00ce, B:49:0x00fe, B:50:0x0111, B:51:0x0113, B:54:0x0118, B:57:0x011d, B:58:0x0137, B:59:0x013e, B:62:0x0152, B:65:0x0155, B:67:0x0169, B:70:0x0170, B:71:0x0173, B:73:0x0185, B:76:0x018c, B:77:0x018f, B:79:0x01a1, B:82:0x01a8, B:83:0x01ab, B:87:0x01d6, B:88:0x01d7, B:89:0x0106, B:91:0x010a, B:92:0x00d3, B:97:0x0083, B:94:0x00af, B:53:0x0114), top: B:1:0x0000, inners: #0 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void injectTabToMessagePage(android.view.View r12, final android.content.Context r13) {
        /*
            Method dump skipped, instructions count: 497
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.Ban2Hook.injectTabToMessagePage(android.view.View, android.content.Context):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectTabToMessagePage$lambda$18(Context context, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        INSTANCE.loadPersistedUsers(context);
        List<DeletedUser> list = deletedUsers;
        synchronized (list) {
            Iterator<T> it = list.iterator();
            while (it.hasNext()) {
                ((DeletedUser) it.next()).setRead(true);
            }
            Unit unit = Unit.INSTANCE;
        }
        Ban2Hook ban2Hook = INSTANCE;
        ban2Hook.persistUsers(context);
        ban2Hook.refreshDeletedUsersTab();
        ban2Hook.showDeletedUsersDialog(context);
    }

    private final ViewGroup findTabContainer(View view) {
        if (!(view instanceof ViewGroup)) {
            return null;
        }
        ViewGroup viewGroup = (ViewGroup) view;
        int childCount = viewGroup.getChildCount();
        boolean z = false;
        for (int i = 0; i < childCount; i++) {
            View childAt = viewGroup.getChildAt(i);
            if (childAt instanceof ViewGroup) {
                ViewGroup viewGroup2 = (ViewGroup) childAt;
                int childCount2 = viewGroup2.getChildCount();
                int i2 = 0;
                while (true) {
                    if (i2 >= childCount2) {
                        break;
                    }
                    if (viewGroup2.getChildAt(i2) instanceof TextView) {
                        z = true;
                        break;
                    }
                    i2++;
                }
            }
            if (z) {
                break;
            }
        }
        if (z && viewGroup.getChildCount() >= 2) {
            return viewGroup;
        }
        int childCount3 = viewGroup.getChildCount();
        for (int i3 = 0; i3 < childCount3; i3++) {
            View childAt2 = viewGroup.getChildAt(i3);
            Intrinsics.checkNotNullExpressionValue(childAt2, "getChildAt(...)");
            ViewGroup findTabContainer = findTabContainer(childAt2);
            if (findTabContainer != null) {
                return findTabContainer;
            }
        }
        return null;
    }

    private final void refreshDeletedUsersTab() {
        Activity activity;
        int size;
        try {
            if (AndroidAppHelper.currentApplication() == null) {
                return;
            }
            Class<?> cls = Class.forName("android.app.ActivityThread");
            Object callStaticMethod = XposedHelpers.callStaticMethod(cls, "currentActivityThread", new Object[0]);
            Field declaredField = cls.getDeclaredField("mActivities");
            declaredField.setAccessible(true);
            Object obj = declaredField.get(callStaticMethod);
            Map map = obj instanceof Map ? (Map) obj : null;
            if (map != null) {
                for (Object obj2 : map.values()) {
                    Field declaredField2 = obj2.getClass().getDeclaredField("activity");
                    declaredField2.setAccessible(true);
                    Object obj3 = declaredField2.get(obj2);
                    activity = obj3 instanceof Activity ? (Activity) obj3 : null;
                    if (activity != null && !activity.isDestroyed() && !activity.isFinishing()) {
                        break;
                    }
                }
            }
            activity = null;
            if (activity == null) {
                return;
            }
            View decorView = activity.getWindow().getDecorView();
            ViewGroup viewGroup = decorView instanceof ViewGroup ? (ViewGroup) decorView : null;
            if (viewGroup == null) {
                return;
            }
            List<DeletedUser> list = deletedUsers;
            synchronized (list) {
                size = list.size();
            }
            for (View view : findAllViewsByTag(viewGroup, "deleted_users_tab")) {
                int i = -1683200;
                if (view instanceof ViewGroup) {
                    TextView findTextViewInGroup = findTextViewInGroup((ViewGroup) view);
                    if (findTextViewInGroup != null) {
                        findTextViewInGroup.setText(size > 0 ? "已注销(" + size + ")" : "已注销");
                    }
                    if (findTextViewInGroup != null) {
                        if (size <= 0) {
                            i = -7829368;
                        }
                        findTextViewInGroup.setTextColor(i);
                    }
                } else if (view instanceof TextView) {
                    ((TextView) view).setText(size > 0 ? "已注销(" + size + ")" : "已注销");
                    TextView textView = (TextView) view;
                    if (size <= 0) {
                        i = -7829368;
                    }
                    textView.setTextColor(i);
                }
            }
        } catch (Throwable unused) {
        }
    }

    private final List<View> findAllViewsByTag(ViewGroup root, String tag) {
        ArrayList arrayList = new ArrayList();
        if (Intrinsics.areEqual(root.getTag(), tag)) {
            arrayList.add(root);
        }
        int childCount = root.getChildCount();
        for (int i = 0; i < childCount; i++) {
            View childAt = root.getChildAt(i);
            if (Intrinsics.areEqual(childAt.getTag(), tag)) {
                Intrinsics.checkNotNull(childAt);
                arrayList.add(childAt);
            }
            if (childAt instanceof ViewGroup) {
                arrayList.addAll(findAllViewsByTag((ViewGroup) childAt, tag));
            }
        }
        return arrayList;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final TextView findTextViewInGroup(ViewGroup group) {
        TextView findTextViewInGroup;
        int childCount = group.getChildCount();
        for (int i = 0; i < childCount; i++) {
            View childAt = group.getChildAt(i);
            if (childAt instanceof TextView) {
                return (TextView) childAt;
            }
            if ((childAt instanceof ViewGroup) && (findTextViewInGroup = findTextViewInGroup((ViewGroup) childAt)) != null) {
                return findTextViewInGroup;
            }
        }
        return null;
    }

    private final void printViewHierarchy(View view, int depth) {
        String str;
        String repeat = StringsKt.repeat("  ", depth);
        String simpleName = view.getClass().getSimpleName();
        try {
            str = view.getResources().getResourceEntryName(view.getId());
        } catch (Throwable unused) {
            str = "no-id";
        }
        XposedBridge.log("【别想玩消失】 " + repeat + simpleName + " (id: " + str + ")");
        if (view instanceof ViewGroup) {
            ViewGroup viewGroup = (ViewGroup) view;
            int childCount = viewGroup.getChildCount();
            for (int i = 0; i < childCount; i++) {
                View childAt = viewGroup.getChildAt(i);
                Intrinsics.checkNotNullExpressionValue(childAt, "getChildAt(...)");
                printViewHierarchy(childAt, depth + 1);
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showDeletedUsersDialog(Context context) {
        try {
            List<DeletedUser> list = deletedUsers;
            synchronized (list) {
                if (list.isEmpty()) {
                    Toast.makeText(context, "暂无已注销用户", 0).show();
                    return;
                }
                List<DeletedUser> list2 = CollectionsKt.toList(list);
                Ban2Hook ban2Hook = INSTANCE;
                boolean isDarkMode = ban2Hook.isDarkMode(context);
                Dialog dialog = new Dialog(context, DialogTheme.INSTANCE.themeRes(context));
                dialog.requestWindowFeature(1);
                dialog.setContentView(ban2Hook.createDeletedUsersListView(context, list2, isDarkMode));
                Window window = dialog.getWindow();
                if (window != null) {
                    window.setLayout((int) (context.getResources().getDisplayMetrics().widthPixels * 0.92f), (int) (context.getResources().getDisplayMetrics().heightPixels * 0.75f));
                }
                try {
                    Window window2 = dialog.getWindow();
                    if (window2 != null) {
                        GradientDrawable gradientDrawable = new GradientDrawable();
                        gradientDrawable.setColor(DialogTheme.INSTANCE.bgColor(context));
                        gradientDrawable.setCornerRadius(DialogTheme.INSTANCE.dp2pxF(context, 18.0f));
                        window2.setBackgroundDrawable(gradientDrawable);
                    }
                } catch (Throwable unused) {
                }
                dialog.show();
                Unit unit = Unit.INSTANCE;
            }
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 显示对话框失败：" + th.getMessage());
        }
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    private final View createDeletedUsersListView(final Context context, List<DeletedUser> users, boolean dark) {
        int dpToPx;
        int dpToPx2;
        int dpToPx3;
        int dpToPx4;
        int dpToPx5;
        int dpToPx6;
        int dpToPx7;
        int dpToPx8;
        int dpToPx9;
        int dpToPx10;
        int dpToPx11;
        int dpToPx12;
        int dpToPx13;
        int dpToPx14;
        int dpToPx15;
        int i = dark ? -14803426 : -657931;
        int i2 = dark ? -13948117 : -1;
        int i3 = dark ? -1644826 : -14540254;
        int i4 = dark ? -6645094 : -6710887;
        ScrollView scrollView = new ScrollView(context);
        scrollView.setBackgroundColor(i);
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(1);
        dpToPx = Ban2HookKt.dpToPx(20, context);
        dpToPx2 = Ban2HookKt.dpToPx(18, context);
        dpToPx3 = Ban2HookKt.dpToPx(20, context);
        dpToPx4 = Ban2HookKt.dpToPx(18, context);
        linearLayout.setPadding(dpToPx, dpToPx2, dpToPx3, dpToPx4);
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        dpToPx5 = Ban2HookKt.dpToPx(16, context);
        linearLayout2.setPadding(0, 0, 0, dpToPx5);
        TextView textView = new TextView(context);
        textView.setText("已注销用户");
        textView.setTextSize(19.0f);
        textView.setTypeface(null, 1);
        textView.setTextColor(i3);
        linearLayout2.addView(textView);
        TextView textView2 = new TextView(context);
        textView2.setText("  " + users.size() + "  ");
        textView2.setTextSize(12.0f);
        textView2.setTypeface(null, 1);
        textView2.setTextColor(-1);
        textView2.setGravity(17);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setShape(0);
        gradientDrawable.setColor(DialogTheme.ACCENT);
        gradientDrawable.setCornerRadius(22.0f);
        textView2.setBackground(gradientDrawable);
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-2, -2);
        dpToPx6 = Ban2HookKt.dpToPx(12, context);
        layoutParams.setMarginStart(dpToPx6);
        textView2.setLayoutParams(layoutParams);
        linearLayout2.addView(textView2);
        linearLayout.addView(linearLayout2);
        TextView textView3 = new TextView(context);
        textView3.setText("这些用户在服务端被标记为已注销，会话已被系统清除");
        textView3.setTextSize(12.0f);
        textView3.setTextColor(i4);
        dpToPx7 = Ban2HookKt.dpToPx(14, context);
        textView3.setPadding(0, 0, 0, dpToPx7);
        textView3.setMaxLines(2);
        linearLayout.addView(textView3);
        LinearLayout linearLayout3 = new LinearLayout(context);
        linearLayout3.setOrientation(1);
        GradientDrawable gradientDrawable2 = new GradientDrawable();
        gradientDrawable2.setShape(0);
        gradientDrawable2.setColor(i2);
        gradientDrawable2.setCornerRadius(16.0f);
        linearLayout3.setBackground(gradientDrawable2);
        dpToPx8 = Ban2HookKt.dpToPx(4, context);
        dpToPx9 = Ban2HookKt.dpToPx(2, context);
        dpToPx10 = Ban2HookKt.dpToPx(4, context);
        dpToPx11 = Ban2HookKt.dpToPx(2, context);
        linearLayout3.setPadding(dpToPx8, dpToPx9, dpToPx10, dpToPx11);
        int i5 = 0;
        for (final DeletedUser deletedUser : users) {
            int i6 = i5 + 1;
            View createDeletedUserItem = createDeletedUserItem(context, deletedUser, dark);
            createDeletedUserItem.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.Ban2Hook$$ExternalSyntheticLambda1
                @Override // android.view.View.OnClickListener
                public final void onClick(View view) {
                    Ban2Hook.createDeletedUsersListView$lambda$30(context, deletedUser, view);
                }
            });
            linearLayout3.addView(createDeletedUserItem);
            if (i5 < users.size() - 1) {
                View view = new View(context);
                LinearLayout.LayoutParams layoutParams2 = new LinearLayout.LayoutParams(-1, 1);
                dpToPx14 = Ban2HookKt.dpToPx(64, context);
                layoutParams2.setMarginStart(dpToPx14);
                dpToPx15 = Ban2HookKt.dpToPx(12, context);
                layoutParams2.setMarginEnd(dpToPx15);
                view.setLayoutParams(layoutParams2);
                view.setBackgroundColor(dark ? -13421773 : -1118482);
                linearLayout3.addView(view);
            }
            i5 = i6;
        }
        linearLayout.addView(linearLayout3);
        TextView textView4 = new TextView(context);
        textView4.setText("清空列表");
        textView4.setTextSize(15.0f);
        textView4.setTextColor(-1);
        textView4.setTypeface(null, 1);
        textView4.setGravity(17);
        GradientDrawable gradientDrawable3 = new GradientDrawable();
        gradientDrawable3.setShape(0);
        gradientDrawable3.setColor(DialogTheme.DANGER);
        gradientDrawable3.setCornerRadius(24.0f);
        textView4.setBackground(gradientDrawable3);
        dpToPx12 = Ban2HookKt.dpToPx(46, context);
        LinearLayout.LayoutParams layoutParams3 = new LinearLayout.LayoutParams(-1, dpToPx12);
        dpToPx13 = Ban2HookKt.dpToPx(20, context);
        layoutParams3.topMargin = dpToPx13;
        textView4.setLayoutParams(layoutParams3);
        textView4.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.Ban2Hook$$ExternalSyntheticLambda2
            @Override // android.view.View.OnClickListener
            public final void onClick(View view2) {
                Ban2Hook.createDeletedUsersListView$lambda$37$lambda$36(context, view2);
            }
        });
        linearLayout.addView(textView4);
        scrollView.addView(linearLayout);
        return scrollView;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createDeletedUsersListView$lambda$30(Context context, DeletedUser user, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(user, "$user");
        INSTANCE.openChatForUser(context, user.getUid(), user.getNickName(), user.getAvatarUrl());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createDeletedUsersListView$lambda$37$lambda$36(final Context context, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Object context2 = view.getContext();
        final Dialog dialog = context2 instanceof Dialog ? (Dialog) context2 : null;
        DialogTheme dialogTheme = DialogTheme.INSTANCE;
        AlertDialog.Builder negativeButton = DialogTheme.INSTANCE.builder(context).setTitle("确认清空").setMessage("确定清空所有已注销用户记录吗？").setPositiveButton("清空", new DialogInterface.OnClickListener() { // from class: com.bood.hook.Ban2Hook$$ExternalSyntheticLambda3
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                Ban2Hook.createDeletedUsersListView$lambda$37$lambda$36$lambda$35(context, dialog, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null);
        Intrinsics.checkNotNullExpressionValue(negativeButton, "setNegativeButton(...)");
        dialogTheme.showStyled(negativeButton);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createDeletedUsersListView$lambda$37$lambda$36$lambda$35(Context context, Dialog dialog, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(context, "$context");
        List<DeletedUser> list = deletedUsers;
        synchronized (list) {
            list.clear();
            notifiedUids.clear();
            Unit unit = Unit.INSTANCE;
        }
        INSTANCE.persistUsers(context);
        Toast.makeText(context, "列表已清空", 0).show();
        if (dialog != null) {
            dialog.dismiss();
        }
    }

    private final View createDeletedUserItem(Context context, DeletedUser user, boolean dark) {
        int dpToPx;
        int dpToPx2;
        int dpToPx3;
        int dpToPx4;
        int dpToPx5;
        int dpToPx6;
        int dpToPx7;
        int dpToPx8;
        int dpToPx9;
        int dpToPx10;
        String formatAbsoluteTime;
        String str;
        int dpToPx11;
        String formatAbsoluteTime2;
        boolean z = !user.getRead() && ((user.getTimestamp() > (System.currentTimeMillis() - 2592000000L) ? 1 : (user.getTimestamp() == (System.currentTimeMillis() - 2592000000L) ? 0 : -1)) > 0);
        int i = dark ? -1644826 : -14540254;
        int i2 = dark ? -6645094 : -6710887;
        int i3 = dark ? -41897 : -50384;
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(0);
        linearLayout.setGravity(16);
        dpToPx = Ban2HookKt.dpToPx(12, context);
        dpToPx2 = Ban2HookKt.dpToPx(12, context);
        dpToPx3 = Ban2HookKt.dpToPx(12, context);
        dpToPx4 = Ban2HookKt.dpToPx(12, context);
        linearLayout.setPadding(dpToPx, dpToPx2, dpToPx3, dpToPx4);
        View view = new View(context);
        view.setTag("user_red_dot");
        view.setVisibility(z ? 0 : 8);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setShape(1);
        gradientDrawable.setColor(DialogTheme.DANGER);
        view.setBackground(gradientDrawable);
        dpToPx5 = Ban2HookKt.dpToPx(10, context);
        dpToPx6 = Ban2HookKt.dpToPx(10, context);
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(dpToPx5, dpToPx6);
        dpToPx7 = Ban2HookKt.dpToPx(8, context);
        layoutParams.setMarginEnd(dpToPx7);
        view.setLayoutParams(layoutParams);
        linearLayout.addView(view);
        ImageView imageView = new ImageView(context);
        dpToPx8 = Ban2HookKt.dpToPx(48, context);
        dpToPx9 = Ban2HookKt.dpToPx(48, context);
        imageView.setLayoutParams(new LinearLayout.LayoutParams(dpToPx8, dpToPx9));
        imageView.setScaleType(ImageView.ScaleType.CENTER_CROP);
        GradientDrawable gradientDrawable2 = new GradientDrawable();
        gradientDrawable2.setShape(1);
        gradientDrawable2.setColor(dark ? -12961222 : -1118482);
        imageView.setImageDrawable(gradientDrawable2);
        String avatarUrl = user.getAvatarUrl();
        if (!(avatarUrl == null || avatarUrl.length() == 0)) {
            try {
                ClassLoader classLoader = appClassLoader;
                Class<?> loadClass = classLoader != null ? classLoader.loadClass("com.bumptech.glide.Glide") : null;
                if (loadClass != null) {
                    Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(loadClass, "with", new Object[]{context}), "load", new Object[]{user.getAvatarUrl()});
                    XposedHelpers.callMethod(callMethod, "circleCrop", new Object[0]);
                    XposedHelpers.callMethod(callMethod, "placeholder", new Object[]{Integer.valueOf(android.R.drawable.ic_menu_myplaces)});
                    XposedHelpers.callMethod(callMethod, "into", new Object[]{imageView});
                }
            } catch (Throwable unused) {
                imageView.setImageResource(android.R.drawable.ic_menu_myplaces);
            }
        } else {
            imageView.setImageResource(android.R.drawable.ic_menu_myplaces);
        }
        linearLayout.addView(imageView);
        View view2 = new View(context);
        dpToPx10 = Ban2HookKt.dpToPx(14, context);
        view2.setLayoutParams(new LinearLayout.LayoutParams(dpToPx10, 1));
        linearLayout.addView(view2);
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(1);
        linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        TextView textView = new TextView(context);
        String nickName = user.getNickName();
        if (nickName == null) {
            nickName = "用户" + user.getUid();
        }
        textView.setText(nickName);
        textView.setTextSize(15.0f);
        if (!z) {
            i = i2;
        }
        textView.setTextColor(i);
        textView.setMaxLines(1);
        textView.setEllipsize(TextUtils.TruncateAt.END);
        linearLayout2.addView(textView);
        TextView textView2 = new TextView(context);
        long currentTimeMillis = System.currentTimeMillis() - user.getTimestamp();
        long j = currentTimeMillis / 60000;
        long j2 = j / 60;
        long j3 = j2 / 24;
        if (currentTimeMillis < 0) {
            formatAbsoluteTime2 = Ban2HookKt.formatAbsoluteTime(user.getTimestamp());
            str = formatAbsoluteTime2;
        } else if (j >= 1) {
            if (j < 60) {
                str = j + "分钟前";
            } else if (j2 < 24) {
                str = j2 + "小时前";
            } else if (j3 >= 30) {
                formatAbsoluteTime = Ban2HookKt.formatAbsoluteTime(user.getTimestamp());
                str = formatAbsoluteTime;
            } else {
                str = j3 + "天前";
            }
        }
        textView2.setText(str);
        textView2.setTextSize(11.0f);
        textView2.setTextColor(i3);
        linearLayout2.addView(textView2);
        linearLayout.addView(linearLayout2);
        TextView textView3 = new TextView(context);
        textView3.setText("›");
        textView3.setTextSize(22.0f);
        textView3.setTextColor(dark ? DialogTheme.NEUTRAL_LIGHT_TEXT : -4473925);
        textView3.setGravity(17);
        textView3.setIncludeFontPadding(false);
        LinearLayout.LayoutParams layoutParams2 = new LinearLayout.LayoutParams(-2, -2);
        dpToPx11 = Ban2HookKt.dpToPx(12, context);
        layoutParams2.setMarginStart(dpToPx11);
        textView3.setLayoutParams(layoutParams2);
        linearLayout.addView(textView3);
        return linearLayout;
    }

    private final void openChatForUser(Context context, long uid, String nickName, String avatarUrl) {
        String str;
        String str2;
        try {
            ClassLoader classLoader = appClassLoader;
            if (classLoader == null) {
                classLoader = context.getClassLoader();
            }
            String[] strArr = {"com.soft.blued.p1095ui.msg.MsgChattingFragment", Config.TargetClasses.MSG_CHATTING_FRAGMENT};
            int i = 0;
            while (true) {
                str = null;
                if (i >= 2) {
                    str2 = null;
                    break;
                }
                str2 = strArr[i];
                try {
                    classLoader.loadClass(str2);
                    break;
                } catch (Throwable unused) {
                    i++;
                }
            }
            if (str2 == null) {
                XposedBridge.log("【别想玩消失】 未找到 MsgChattingFragment 类");
                Toast.makeText(context, "未找到聊天Fragment", 0).show();
                return;
            }
            String[] strArr2 = {"com.blued.android.core.p223ui.TerminalActivity", "com.blued.android.core.ui.TerminalActivity"};
            int i2 = 0;
            while (true) {
                if (i2 >= 2) {
                    break;
                }
                String str3 = strArr2[i2];
                try {
                    classLoader.loadClass(str3);
                    str = str3;
                    break;
                } catch (Throwable unused2) {
                    i2++;
                }
            }
            if (str == null) {
                XposedBridge.log("【别想玩消失】 未找到 TerminalActivity 类");
                Toast.makeText(context, "未找到TerminalActivity", 0).show();
                return;
            }
            Bundle bundle = new Bundle();
            bundle.putLong("passby_session_id", uid);
            if (nickName == null) {
                nickName = "";
            }
            bundle.putString("passby_nick_name", nickName);
            if (avatarUrl == null) {
                avatarUrl = "";
            }
            bundle.putString("passby_avatar", avatarUrl);
            bundle.putInt("passby_vbadge", 0);
            bundle.putInt("passby_vip_grade", 0);
            bundle.putInt("passby_is_vip_annual", 0);
            bundle.putInt("passby_vip_exp_lvl", 0);
            bundle.putString("passby_last_msg_distance", "");
            bundle.putBoolean("passby_session_secret", false);
            bundle.putInt("passby_is_hide_vip_look", 0);
            bundle.putShort("passby_session_type", (short) 2);
            bundle.putSerializable("feed_id", "");
            Intent intent = new Intent(context, classLoader.loadClass(str));
            intent.putExtra("arg_fragment_class_name", str2);
            intent.putExtra("arg_fragment_args", bundle);
            intent.addFlags(268435456);
            context.startActivity(intent);
            XposedBridge.log("【别想玩消失】 ✅ 通过 TerminalActivity Intent 打开聊天成功: uid=" + uid);
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 打开聊天异常: " + th.getMessage());
            Toast.makeText(context, "打开失败: " + th.getMessage(), 0).show();
        }
    }

    private final void updateDeletedTabBadge(TextView tab) {
        if (tab == null) {
            return;
        }
        try {
            List<DeletedUser> list = deletedUsers;
            synchronized (list) {
                int size = list.size();
                if (size > 0) {
                    tab.setText("已注销用户 (" + size + ")");
                } else {
                    tab.setText("已注销用户");
                }
                Unit unit = Unit.INSTANCE;
            }
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final Handler getMainHandler() {
        return (Handler) mainHandler.getValue();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showNotification(final String text) {
        try {
            final Application currentApplication = AndroidAppHelper.currentApplication();
            getMainHandler().post(new Runnable() { // from class: com.bood.hook.Ban2Hook$$ExternalSyntheticLambda4
                @Override // java.lang.Runnable
                public final void run() {
                    Ban2Hook.showNotification$lambda$53(currentApplication, text);
                }
            });
        } catch (Throwable th) {
            XposedBridge.log("【别想玩消失】 Toast 失败：" + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showNotification$lambda$53(Application application, String text) {
        Intrinsics.checkNotNullParameter(text, "$text");
        try {
            Toast.makeText(application, "【别想玩消失】 " + text, 0).show();
        } catch (Throwable unused) {
        }
    }
}
