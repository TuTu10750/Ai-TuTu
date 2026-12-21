package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import android.content.Context;
import android.content.DialogInterface;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.view.View;
import android.view.ViewGroup;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Spinner;
import android.widget.SpinnerAdapter;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.os.EnvironmentCompat;
import androidx.core.view.ViewCompat;
import androidx.exifinterface.media.ExifInterface;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.LinkedList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.ArraysKt;
import kotlin.collections.CollectionsKt;
import kotlin.collections.IntIterator;
import kotlin.concurrent.ThreadsKt;
import kotlin.enums.EnumEntries;
import kotlin.enums.EnumEntriesKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.ranges.IntRange;
import kotlin.ranges.RangesKt;
import kotlin.text.StringsKt;
import org.json.JSONObject;

/* compiled from: NearbyPeopleHook.kt */
@Metadata(d1 = {"\u0000\u008a\u0001\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\t\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\t\n\u0002\u0018\u0002\n\u0002\b\u0007\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u0000\n\u0002\b\u0005\n\u0002\u0010\u000b\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010%\n\u0002\b\u0002\n\u0002\u0010#\n\u0000\n\u0002\u0010\u0002\n\u0002\b\b\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0002\b\u0007\n\u0002\u0010$\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0016\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001eB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0012\u00105\u001a\u0002062\b\u00107\u001a\u0004\u0018\u00010!H\u0002J\u0010\u00108\u001a\u0002062\u0006\u00109\u001a\u00020'H\u0002J\b\u0010:\u001a\u000206H\u0002J\b\u0010;\u001a\u00020\u0004H\u0002J\b\u0010<\u001a\u00020\u0004H\u0002J\u0018\u0010=\u001a\u00020\u00042\u0006\u0010>\u001a\u00020?2\u0006\u0010@\u001a\u00020AH\u0002J\b\u0010B\u001a\u000206H\u0002J\u0017\u0010C\u001a\u0004\u0018\u00010\u00062\u0006\u0010D\u001a\u00020!H\u0002¢\u0006\u0002\u0010EJ\b\u0010F\u001a\u000206H\u0002J\b\u0010G\u001a\u000206H\u0002J\u0014\u0010H\u001a\u000e\u0012\u0004\u0012\u00020\t\u0012\u0004\u0012\u00020\t0IH\u0002J\u0010\u0010J\u001a\u00020\t2\u0006\u0010K\u001a\u00020\tH\u0002J\u0012\u0010L\u001a\u0004\u0018\u00010!2\u0006\u0010M\u001a\u00020!H\u0002J\u0010\u0010N\u001a\u0002062\u0006\u0010O\u001a\u00020PH\u0016J\u0010\u0010Q\u001a\u00020'2\u0006\u0010>\u001a\u00020?H\u0002J\u0010\u0010R\u001a\u00020'2\u0006\u0010>\u001a\u00020?H\u0002J\u0010\u0010S\u001a\u00020'2\u0006\u0010K\u001a\u00020\u0006H\u0002J\b\u0010T\u001a\u000206H\u0002J\b\u0010U\u001a\u000206H\u0002J\b\u0010V\u001a\u000206H\u0002J\u000e\u0010W\u001a\u0002062\u0006\u0010K\u001a\u00020\u0006J\b\u0010X\u001a\u000206H\u0002J\b\u0010Y\u001a\u00020'H\u0002J\b\u0010Z\u001a\u000206H\u0002J\n\u0010[\u001a\u0004\u0018\u00010\tH\u0002J\b\u0010\\\u001a\u000206H\u0002J\b\u0010]\u001a\u000206H\u0002J\b\u0010^\u001a\u000206H\u0002J\b\u0010_\u001a\u000206H\u0002J\u0012\u0010`\u001a\u00020\t2\b\u0010a\u001a\u0004\u0018\u00010\tH\u0002J\u0010\u0010b\u001a\u0002062\u0006\u0010c\u001a\u00020\u0004H\u0002J\b\u0010d\u001a\u000206H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\n\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\f\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\r\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u000e\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u000f\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0010\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0011\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u001c\u0010\u0012\u001a\u0004\u0018\u00010\u0013X\u0080\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u0014\u0010\u0015\"\u0004\b\u0016\u0010\u0017R\u000e\u0010\u0018\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0019\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u001a\u001a\u00020\u001bX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u001c\u001a\u00020\u001dX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u001e\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\u001f\u001a\u0004\u0018\u00010\tX\u0082\u000e¢\u0006\u0002\n\u0000R\u001c\u0010 \u001a\u0004\u0018\u00010!X\u0080\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\"\u0010#\"\u0004\b$\u0010%R\u000e\u0010&\u001a\u00020'X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010(\u001a\u00020\tX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010)\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010*\u001a\u0004\u0018\u00010+X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010,\u001a\u0004\u0018\u00010+X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010-\u001a\u0004\u0018\u00010+X\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010.\u001a\b\u0012\u0004\u0012\u00020\u00060/X\u0082\u0004¢\u0006\u0002\n\u0000R\u001a\u00100\u001a\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020\u000601X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u00102\u001a\u00020'X\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u00103\u001a\b\u0012\u0004\u0012\u00020\u000604X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006f"}, d2 = {"Lcom/bood/hook/NearbyPeopleHook;", "Lcom/bood/hook/BaseHook;", "()V", "DEFAULT_TARGET_USERS", "", "LOAD_MORE_DELAY", "", "MAX_LOAD_MORE_RETRY", "PREF_KEY_FIND_TARGET", "", "PREF_KEY_SKIP_RECENTLY", "PREF_KEY_SKIP_TIME_UNIT", "PREF_KEY_SKIP_TIME_VALUE", "PREF_KEY_VISIT_TIMES", "SORT_NEARBY", "SORT_ONLINE", "TAG", "USER_DELAY", "classLoader", "Ljava/lang/ClassLoader;", "getClassLoader$app_release", "()Ljava/lang/ClassLoader;", "setClassLoader$app_release", "(Ljava/lang/ClassLoader;)V", "countTotal", "currentCount", "currentState", "Lcom/bood/hook/NearbyPeopleHook$State;", "handler", "Landroid/os/Handler;", "loadMoreRetryCount", "lockedSortBy", "nearbyPeopleFragment", "", "getNearbyPeopleFragment$app_release", "()Ljava/lang/Object;", "setNearbyPeopleFragment$app_release", "(Ljava/lang/Object;)V", "skipRecentlyVisited", "", "skipTimeUnit", "skipTimeValue", "tvCurrentUser", "Landroid/widget/TextView;", "tvCurrentUserInline", "tvFindPeople", "userQueue", "Ljava/util/LinkedList;", "userVisitTimes", "", "visitTimesLoaded", "visitedUids", "", "applyLockedSortBy", "", "presenter", "applyStatusBarVisibility", "active", "collectAndProcess", "collectUsersFromAdapter", "collectUsersFromPresenterCache", "dp2px", "context", "Landroid/content/Context;", "dp", "", "ensureVisitTimesLoaded", "extractUidFromPresenterItem", "item", "(Ljava/lang/Object;)Ljava/lang/Long;", "finishProcess", "forceRefreshNearbyList", "getAuthHeaders", "", "getBluedUserAPI", "uid", "getPresenter", "fragment", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "isDarkMode", "isFindTargetEnabled", "isUserVisitedInLastHour", "loadVisitTimes", "pauseProcess", "processUserQueue", "recordUserVisit", "requestMoreAndCollect", "requestMoreUsers", "resetProcess", "resolveCurrentSortBy", "resumeProcess", "saveVisitTimes", "showFindTargetDialog", "showRefreshReminder", "sortModeText", "sortBy", "startProcess", "targetUsers", "toggleProcess", "State", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class NearbyPeopleHook implements BaseHook {
    private static final int DEFAULT_TARGET_USERS = 300;
    private static final long LOAD_MORE_DELAY = 2500;
    private static final int MAX_LOAD_MORE_RETRY = 40;
    private static final String PREF_KEY_FIND_TARGET = "switch_find_target";
    private static final String PREF_KEY_SKIP_RECENTLY = "skip_recently_visited";
    private static final String PREF_KEY_SKIP_TIME_UNIT = "skip_time_unit";
    private static final String PREF_KEY_SKIP_TIME_VALUE = "skip_time_value";
    private static final String PREF_KEY_VISIT_TIMES = "user_visit_times";
    private static final String SORT_NEARBY = "distance";
    private static final String SORT_ONLINE = "online";
    private static final String TAG = "NearbyPeopleHook";
    private static final long USER_DELAY = 1500;
    private static ClassLoader classLoader;
    private static int currentCount;
    private static int loadMoreRetryCount;
    private static String lockedSortBy;
    private static Object nearbyPeopleFragment;
    private static TextView tvCurrentUser;
    private static TextView tvCurrentUserInline;
    private static TextView tvFindPeople;
    private static boolean visitTimesLoaded;
    public static final NearbyPeopleHook INSTANCE = new NearbyPeopleHook();
    private static final Handler handler = new Handler(Looper.getMainLooper());
    private static final LinkedList<Long> userQueue = new LinkedList<>();
    private static volatile State currentState = State.IDLE;
    private static int countTotal = 300;
    private static final Set<Long> visitedUids = new LinkedHashSet();
    private static final Map<Long, Long> userVisitTimes = new LinkedHashMap();
    private static boolean skipRecentlyVisited = true;
    private static String skipTimeUnit = "hour";
    private static int skipTimeValue = 1;

    /* compiled from: NearbyPeopleHook.kt */
    @Metadata(k = 3, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public /* synthetic */ class WhenMappings {
        public static final /* synthetic */ int[] $EnumSwitchMapping$0;

        static {
            int[] iArr = new int[State.values().length];
            try {
                iArr[State.IDLE.ordinal()] = 1;
            } catch (NoSuchFieldError unused) {
            }
            try {
                iArr[State.RUNNING.ordinal()] = 2;
            } catch (NoSuchFieldError unused2) {
            }
            try {
                iArr[State.PAUSED.ordinal()] = 3;
            } catch (NoSuchFieldError unused3) {
            }
            try {
                iArr[State.COMPLETED.ordinal()] = 4;
            } catch (NoSuchFieldError unused4) {
            }
            $EnumSwitchMapping$0 = iArr;
        }
    }

    private NearbyPeopleHook() {
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Failed to restore enum class, 'enum' modifier and super class removed */
    /* JADX WARN: Unknown enum class pattern. Please report as an issue! */
    /* compiled from: NearbyPeopleHook.kt */
    @Metadata(d1 = {"\u0000\f\n\u0002\u0018\u0002\n\u0002\u0010\u0010\n\u0002\b\u0006\b\u0082\u0081\u0002\u0018\u00002\b\u0012\u0004\u0012\u00020\u00000\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002j\u0002\b\u0003j\u0002\b\u0004j\u0002\b\u0005j\u0002\b\u0006¨\u0006\u0007"}, d2 = {"Lcom/bood/hook/NearbyPeopleHook$State;", "", "(Ljava/lang/String;I)V", "IDLE", "RUNNING", "PAUSED", "COMPLETED", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    static final class State {
        private static final /* synthetic */ EnumEntries $ENTRIES;
        private static final /* synthetic */ State[] $VALUES;
        public static final State IDLE = new State("IDLE", 0);
        public static final State RUNNING = new State("RUNNING", 1);
        public static final State PAUSED = new State("PAUSED", 2);
        public static final State COMPLETED = new State("COMPLETED", 3);

        private static final /* synthetic */ State[] $values() {
            return new State[]{IDLE, RUNNING, PAUSED, COMPLETED};
        }

        public static EnumEntries<State> getEntries() {
            return $ENTRIES;
        }

        public static State valueOf(String str) {
            return (State) Enum.valueOf(State.class, str);
        }

        public static State[] values() {
            return (State[]) $VALUES.clone();
        }

        private State(String str, int i) {
        }

        static {
            State[] $values = $values();
            $VALUES = $values;
            $ENTRIES = EnumEntriesKt.enumEntries($values);
        }
    }

    public final ClassLoader getClassLoader$app_release() {
        return classLoader;
    }

    public final void setClassLoader$app_release(ClassLoader classLoader2) {
        classLoader = classLoader2;
    }

    public final Object getNearbyPeopleFragment$app_release() {
        return nearbyPeopleFragment;
    }

    public final void setNearbyPeopleFragment$app_release(Object obj) {
        nearbyPeopleFragment = obj;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isFindTargetEnabled(Context context) {
        return Config.INSTANCE.isFeatureEnabled(PREF_KEY_FIND_TARGET, context);
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        classLoader = lpparam.classLoader;
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.soft.blued.BluedApplication");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.NearbyPeopleHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreate"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.NearbyPeopleHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.thisObject;
                    Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.content.Context");
                    Context context = (Context) obj;
                    try {
                        NearbyPeopleHook$init$2$receiver$1 nearbyPeopleHook$init$2$receiver$1 = new NearbyPeopleHook$init$2$receiver$1();
                        IntentFilter intentFilter = new IntentFilter("com.bood.hook.MAIN_SYNC_PUSH");
                        if (Build.VERSION.SDK_INT >= 33) {
                            context.registerReceiver(nearbyPeopleHook$init$2$receiver$1, intentFilter, 2);
                        } else {
                            context.registerReceiver(nearbyPeopleHook$init$2$receiver$1, intentFilter);
                        }
                    } catch (Throwable unused) {
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            XposedHelpers.findAndHookConstructor("com.soft.blued.ui.find.fragment.NearbyPeopleFragment_ViewBinding", lpparam.classLoader, new Object[]{XposedHelpers.findClass("com.soft.blued.ui.find.fragment.NearbyPeopleFragment", lpparam.classLoader), View.class, new NearbyPeopleHook$init$3()});
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 初始化 Hook 失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final synchronized void toggleProcess() {
        int i = WhenMappings.$EnumSwitchMapping$0[currentState.ordinal()];
        if (i == 1) {
            showFindTargetDialog();
        } else if (i == 2) {
            pauseProcess();
        } else if (i == 3) {
            resumeProcess();
        } else if (i == 4) {
            resetProcess();
            showFindTargetDialog();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    /* JADX WARN: Type inference failed for: r15v1, types: [com.bood.hook.NearbyPeopleHook$showFindTargetDialog$timeValueSpinner$1$adapter$1] */
    private final void showFindTargetDialog() {
        TextView textView = tvFindPeople;
        final Context context = textView != null ? textView.getContext() : null;
        if (context == null) {
            return;
        }
        ensureVisitTimesLoaded();
        boolean isDarkMode = isDarkMode(context);
        int i = isDarkMode ? -1 : ViewCompat.MEASURED_STATE_MASK;
        int parseColor = isDarkMode ? Color.parseColor("#B0B0B0") : -7829368;
        int parseColor2 = isDarkMode ? Color.parseColor("#2B2B2B") : -1;
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(1);
        NearbyPeopleHook nearbyPeopleHook = INSTANCE;
        int dp2px = nearbyPeopleHook.dp2px(context, 15.0f);
        linearLayout.setPadding(dp2px, dp2px, dp2px, 0);
        linearLayout.setBackgroundColor(parseColor2);
        final EditText editText = new EditText(context);
        editText.setInputType(2);
        editText.setText("300");
        editText.setSelection(editText.getText().length());
        editText.setHint("请输入访问人数");
        editText.setTextColor(i);
        editText.setHintTextColor(parseColor);
        linearLayout.addView(editText);
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        linearLayout2.setPadding(0, nearbyPeopleHook.dp2px(context, 10.0f), 0, 0);
        final CheckBox checkBox = new CheckBox(context);
        checkBox.setText("跳过");
        checkBox.setChecked(skipRecentlyVisited);
        checkBox.setTextColor(i);
        linearLayout2.addView(checkBox);
        final Spinner spinner = new Spinner(context);
        IntRange intRange = new IntRange(1, 24);
        ArrayList arrayList = new ArrayList(CollectionsKt.collectionSizeOrDefault(intRange, 10));
        Iterator<Integer> it = intRange.iterator();
        while (it.hasNext()) {
            arrayList.add(String.valueOf(((IntIterator) it).nextInt()));
        }
        String[] strArr = (String[]) arrayList.toArray(new String[0]);
        String[] strArr2 = {"1", ExifInterface.GPS_MEASUREMENT_3D, "5", "7"};
        final String[] strArr3 = Intrinsics.areEqual(skipTimeUnit, "hour") ? strArr : strArr2;
        ?? r15 = new ArrayAdapter<String>(context, strArr3) { // from class: com.bood.hook.NearbyPeopleHook$showFindTargetDialog$timeValueSpinner$1$adapter$1
            @Override // android.widget.ArrayAdapter, android.widget.Adapter
            public View getView(int position, View convertView, ViewGroup parent) {
                Intrinsics.checkNotNullParameter(parent, "parent");
                View view = super.getView(position, convertView, parent);
                Intrinsics.checkNotNullExpressionValue(view, "getView(...)");
                TextView textView2 = view instanceof TextView ? (TextView) view : null;
                if (textView2 != null) {
                    textView2.setGravity(17);
                }
                return view;
            }

            @Override // android.widget.ArrayAdapter, android.widget.BaseAdapter, android.widget.SpinnerAdapter
            public View getDropDownView(int position, View convertView, ViewGroup parent) {
                Intrinsics.checkNotNullParameter(parent, "parent");
                View dropDownView = super.getDropDownView(position, convertView, parent);
                TextView textView2 = dropDownView instanceof TextView ? (TextView) dropDownView : null;
                if (textView2 != null) {
                    textView2.setGravity(17);
                }
                Intrinsics.checkNotNull(dropDownView);
                return dropDownView;
            }
        };
        r15.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spinner.setAdapter((SpinnerAdapter) r15);
        if (!Intrinsics.areEqual(skipTimeUnit, "hour")) {
            strArr = strArr2;
        }
        spinner.setSelection(RangesKt.coerceAtLeast(ArraysKt.indexOf(strArr, String.valueOf(skipTimeValue)), 0));
        NearbyPeopleHook nearbyPeopleHook2 = INSTANCE;
        spinner.setLayoutParams(new LinearLayout.LayoutParams(nearbyPeopleHook2.dp2px(context, 85.0f), -2));
        linearLayout2.addView(spinner);
        final Spinner spinner2 = new Spinner(context);
        ArrayAdapter arrayAdapter = new ArrayAdapter(context, android.R.layout.simple_spinner_item, new String[]{"小时", "天"});
        arrayAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spinner2.setAdapter((SpinnerAdapter) arrayAdapter);
        spinner2.setSelection(1 ^ (Intrinsics.areEqual(skipTimeUnit, "hour") ? 1 : 0));
        spinner2.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() { // from class: com.bood.hook.NearbyPeopleHook$showFindTargetDialog$timeUnitSpinner$1$1
            @Override // android.widget.AdapterView.OnItemSelectedListener
            public void onNothingSelected(AdapterView<?> parent) {
            }

            @Override // android.widget.AdapterView.OnItemSelectedListener
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                String str;
                String[] strArr4;
                String str2 = position == 0 ? "hour" : "day";
                str = NearbyPeopleHook.skipTimeUnit;
                if (Intrinsics.areEqual(str2, str)) {
                    return;
                }
                NearbyPeopleHook nearbyPeopleHook3 = NearbyPeopleHook.INSTANCE;
                NearbyPeopleHook.skipTimeUnit = str2;
                if (!Intrinsics.areEqual(str2, "hour")) {
                    strArr4 = new String[]{"1", ExifInterface.GPS_MEASUREMENT_3D, "5", "7"};
                } else {
                    IntRange intRange2 = new IntRange(1, 24);
                    ArrayList arrayList2 = new ArrayList(CollectionsKt.collectionSizeOrDefault(intRange2, 10));
                    Iterator<Integer> it2 = intRange2.iterator();
                    while (it2.hasNext()) {
                        arrayList2.add(String.valueOf(((IntIterator) it2).nextInt()));
                    }
                    strArr4 = (String[]) arrayList2.toArray(new String[0]);
                }
                ArrayAdapter arrayAdapter2 = new ArrayAdapter(context, android.R.layout.simple_spinner_item, strArr4);
                arrayAdapter2.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                spinner.setAdapter((SpinnerAdapter) arrayAdapter2);
                spinner.setSelection(0);
            }
        });
        linearLayout2.addView(spinner2);
        TextView textView2 = new TextView(context);
        textView2.setText("内已访问过的用户");
        textView2.setTextColor(i);
        linearLayout2.addView(textView2);
        linearLayout.addView(linearLayout2);
        final CheckBox checkBox2 = new CheckBox(context);
        checkBox2.setText("跳过不想访问的人(" + SkipUsersHook.INSTANCE.getSkipListSize() + "人)");
        checkBox2.setChecked(SkipUsersHook.INSTANCE.isSkipEnabled());
        checkBox2.setPadding(0, nearbyPeopleHook2.dp2px(context, 10.0f), 0, 0);
        checkBox2.setTextColor(i);
        checkBox2.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda3
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean showFindTargetDialog$lambda$9$lambda$8;
                showFindTargetDialog$lambda$9$lambda$8 = NearbyPeopleHook.showFindTargetDialog$lambda$9$lambda$8(context, view);
                return showFindTargetDialog$lambda$9$lambda$8;
            }
        });
        linearLayout.addView(checkBox2);
        DialogTheme.INSTANCE.style(DialogTheme.INSTANCE.builder(context).setCustomTitle(DialogTheme.INSTANCE.titleView(context, "你痒了么？", "每访问 60 个用户需要返回身边列表等待刷新")).setView(linearLayout).setPositiveButton("开始", new DialogInterface.OnClickListener() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda4
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                NearbyPeopleHook.showFindTargetDialog$lambda$10(editText, context, checkBox, spinner2, spinner, checkBox2, dialogInterface, i2);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showFindTargetDialog$lambda$9$lambda$8(Context context, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        SkipUsersHook.INSTANCE.showSkipListDialog(context);
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showFindTargetDialog$lambda$10(EditText input, Context context, CheckBox skipCheckBox, Spinner timeUnitSpinner, Spinner timeValueSpinner, CheckBox skipUsersCheckBox, DialogInterface dialogInterface, int i) {
        String obj;
        String obj2;
        Integer intOrNull;
        Intrinsics.checkNotNullParameter(input, "$input");
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(skipCheckBox, "$skipCheckBox");
        Intrinsics.checkNotNullParameter(timeUnitSpinner, "$timeUnitSpinner");
        Intrinsics.checkNotNullParameter(timeValueSpinner, "$timeValueSpinner");
        Intrinsics.checkNotNullParameter(skipUsersCheckBox, "$skipUsersCheckBox");
        Editable text = input.getText();
        int intValue = (text == null || (obj = text.toString()) == null || (obj2 = StringsKt.trim((CharSequence) obj).toString()) == null || (intOrNull = StringsKt.toIntOrNull(obj2)) == null) ? 300 : intOrNull.intValue();
        if (intValue <= 0) {
            Toast.makeText(context, "请输入大于0的访问人数", 0).show();
            return;
        }
        NearbyPeopleHook nearbyPeopleHook = INSTANCE;
        skipRecentlyVisited = skipCheckBox.isChecked();
        skipTimeUnit = timeUnitSpinner.getSelectedItemPosition() == 0 ? "hour" : "day";
        Integer intOrNull2 = StringsKt.toIntOrNull(timeValueSpinner.getSelectedItem().toString());
        skipTimeValue = intOrNull2 != null ? intOrNull2.intValue() : 1;
        SkipUsersHook.INSTANCE.setSkipEnabled(skipUsersCheckBox.isChecked());
        nearbyPeopleHook.saveVisitTimes();
        nearbyPeopleHook.startProcess(intValue);
    }

    private final int dp2px(Context context, float dp) {
        return (int) (dp * context.getResources().getDisplayMetrics().density);
    }

    private final void startProcess(int targetUsers) {
        String resolveCurrentSortBy = resolveCurrentSortBy();
        lockedSortBy = resolveCurrentSortBy;
        String sortModeText = sortModeText(resolveCurrentSortBy);
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("用户访问中(" + sortModeText + ")...");
        }
        String str = lockedSortBy;
        if (str == null) {
            str = EnvironmentCompat.MEDIA_UNKNOWN;
        }
        XposedBridge.log("NearbyPeopleHook 用户访问中，锁定列表类型: " + sortModeText + "(" + str + ")");
        currentState = State.RUNNING;
        currentCount = 0;
        loadMoreRetryCount = 0;
        userQueue.clear();
        visitedUids.clear();
        countTotal = targetUsers;
        applyStatusBarVisibility(true);
        showRefreshReminder();
        collectAndProcess();
    }

    private final void collectAndProcess() {
        if (currentState != State.RUNNING) {
            return;
        }
        if (currentCount >= countTotal) {
            finishProcess();
            return;
        }
        int collectUsersFromAdapter = collectUsersFromAdapter();
        int collectUsersFromPresenterCache = collectUsersFromPresenterCache();
        int i = collectUsersFromAdapter + collectUsersFromPresenterCache;
        if (i > 0) {
            loadMoreRetryCount = 0;
        }
        XposedBridge.log("NearbyPeopleHook 本次收集到 " + i + " 名新用户(adapter=" + collectUsersFromAdapter + ", presenter=" + collectUsersFromPresenterCache + ")，队列: " + userQueue.size());
        if (!r3.isEmpty()) {
            processUserQueue();
        } else {
            requestMoreAndCollect();
        }
    }

    private final void requestMoreAndCollect() {
        if (currentState != State.RUNNING) {
            return;
        }
        if (currentCount >= countTotal) {
            finishProcess();
            return;
        }
        int i = loadMoreRetryCount + 1;
        loadMoreRetryCount = i;
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("拉取第" + i + "轮...");
        }
        if (!requestMoreUsers()) {
            XposedBridge.log("NearbyPeopleHook 本轮加载更多未触发成功，等待下一轮重试");
        }
        if (loadMoreRetryCount % 40 == 0) {
            XposedBridge.log("NearbyPeopleHook 连续 40 轮未拿到新用户，触发一次强制刷新");
            forceRefreshNearbyList();
        }
        handler.postDelayed(new Runnable() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda1
            @Override // java.lang.Runnable
            public final void run() {
                NearbyPeopleHook.requestMoreAndCollect$lambda$11();
            }
        }, LOAD_MORE_DELAY);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void requestMoreAndCollect$lambda$11() {
        INSTANCE.collectAndProcess();
    }

    private final boolean requestMoreUsers() {
        Method method;
        Object obj = nearbyPeopleFragment;
        if (obj == null) {
            return false;
        }
        Object presenter = getPresenter(obj);
        applyLockedSortBy(presenter);
        if (presenter != null) {
            try {
                Method[] methods = presenter.getClass().getMethods();
                Intrinsics.checkNotNullExpressionValue(methods, "getMethods(...)");
                Method[] methodArr = methods;
                int length = methodArr.length;
                int i = 0;
                while (true) {
                    if (i >= length) {
                        method = null;
                        break;
                    }
                    method = methodArr[i];
                    Method method2 = method;
                    if (Intrinsics.areEqual(method2.getName(), "mo21660b") && method2.getParameterTypes().length == 1) {
                        break;
                    }
                    i++;
                }
                Method method3 = method;
                if (method3 != null) {
                    method3.setAccessible(true);
                    method3.invoke(presenter, null);
                    XposedBridge.log("NearbyPeopleHook 已调用 Presenter.mo21660b(null) 触发分页");
                    return true;
                }
            } catch (Throwable th) {
                XposedBridge.log("NearbyPeopleHook 调用 Presenter.mo21660b 失败: " + th.getMessage());
            }
        }
        if (presenter != null) {
            try {
                XposedHelpers.callMethod(presenter, "m21667f", new Object[0]);
                XposedBridge.log("NearbyPeopleHook 已调用 Presenter.m21667f() 触发分页");
                return true;
            } catch (Throwable th2) {
                XposedBridge.log("NearbyPeopleHook 调用 Presenter.m21667f 失败，尝试滚动兜底: " + th2.getMessage());
            }
        }
        try {
            final Object objectField = XposedHelpers.getObjectField(obj, "mRecyclerView");
            if (objectField == null) {
                return false;
            }
            handler.post(new Runnable() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda2
                @Override // java.lang.Runnable
                public final void run() {
                    NearbyPeopleHook.requestMoreUsers$lambda$13(objectField);
                }
            });
            return true;
        } catch (Throwable th3) {
            XposedBridge.log("NearbyPeopleHook 请求更多用户失败: " + th3.getMessage());
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:12:0x003f A[Catch: all -> 0x0084, TryCatch #0 {all -> 0x0084, blocks: (B:3:0x0005, B:5:0x001a, B:7:0x0030, B:9:0x0036, B:12:0x003f, B:13:0x005b), top: B:2:0x0005 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static final void requestMoreUsers$lambda$13(java.lang.Object r7) {
        /*
            java.lang.String r0 = "$recyclerView"
            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r7, r0)
            java.lang.Class r0 = r7.getClass()     // Catch: java.lang.Throwable -> L84
            java.lang.String r1 = "getAdapter"
            r2 = 0
            java.lang.Class[] r3 = new java.lang.Class[r2]     // Catch: java.lang.Throwable -> L84
            java.lang.reflect.Method r0 = r0.getMethod(r1, r3)     // Catch: java.lang.Throwable -> L84
            java.lang.Object[] r1 = new java.lang.Object[r2]     // Catch: java.lang.Throwable -> L84
            java.lang.Object r0 = r0.invoke(r7, r1)     // Catch: java.lang.Throwable -> L84
            if (r0 == 0) goto L3b
            java.lang.Class r1 = r0.getClass()     // Catch: java.lang.Throwable -> L84
            java.lang.String r3 = "getItemCount"
            java.lang.Class[] r4 = new java.lang.Class[r2]     // Catch: java.lang.Throwable -> L84
            java.lang.reflect.Method r1 = r1.getMethod(r3, r4)     // Catch: java.lang.Throwable -> L84
            java.lang.Object[] r3 = new java.lang.Object[r2]     // Catch: java.lang.Throwable -> L84
            java.lang.Object r0 = r1.invoke(r0, r3)     // Catch: java.lang.Throwable -> L84
            boolean r1 = r0 instanceof java.lang.Integer     // Catch: java.lang.Throwable -> L84
            if (r1 == 0) goto L33
            java.lang.Integer r0 = (java.lang.Integer) r0     // Catch: java.lang.Throwable -> L84
            goto L34
        L33:
            r0 = 0
        L34:
            if (r0 == 0) goto L3b
            int r0 = r0.intValue()     // Catch: java.lang.Throwable -> L84
            goto L3c
        L3b:
            r0 = r2
        L3c:
            r1 = 1
            if (r0 <= r1) goto L5b
            java.lang.Class r3 = r7.getClass()     // Catch: java.lang.Throwable -> L84
            java.lang.String r4 = "scrollToPosition"
            java.lang.Class[] r5 = new java.lang.Class[r1]     // Catch: java.lang.Throwable -> L84
            java.lang.Class r6 = java.lang.Integer.TYPE     // Catch: java.lang.Throwable -> L84
            r5[r2] = r6     // Catch: java.lang.Throwable -> L84
            java.lang.reflect.Method r3 = r3.getMethod(r4, r5)     // Catch: java.lang.Throwable -> L84
            java.lang.Object[] r4 = new java.lang.Object[r1]     // Catch: java.lang.Throwable -> L84
            int r0 = r0 - r1
            java.lang.Integer r0 = java.lang.Integer.valueOf(r0)     // Catch: java.lang.Throwable -> L84
            r4[r2] = r0     // Catch: java.lang.Throwable -> L84
            r3.invoke(r7, r4)     // Catch: java.lang.Throwable -> L84
        L5b:
            java.lang.Class r0 = r7.getClass()     // Catch: java.lang.Throwable -> L84
            java.lang.String r3 = "smoothScrollBy"
            r4 = 2
            java.lang.Class[] r5 = new java.lang.Class[r4]     // Catch: java.lang.Throwable -> L84
            java.lang.Class r6 = java.lang.Integer.TYPE     // Catch: java.lang.Throwable -> L84
            r5[r2] = r6     // Catch: java.lang.Throwable -> L84
            java.lang.Class r6 = java.lang.Integer.TYPE     // Catch: java.lang.Throwable -> L84
            r5[r1] = r6     // Catch: java.lang.Throwable -> L84
            java.lang.reflect.Method r0 = r0.getMethod(r3, r5)     // Catch: java.lang.Throwable -> L84
            java.lang.Object[] r3 = new java.lang.Object[r4]     // Catch: java.lang.Throwable -> L84
            java.lang.Integer r4 = java.lang.Integer.valueOf(r2)     // Catch: java.lang.Throwable -> L84
            r3[r2] = r4     // Catch: java.lang.Throwable -> L84
            r2 = 1800(0x708, float:2.522E-42)
            java.lang.Integer r2 = java.lang.Integer.valueOf(r2)     // Catch: java.lang.Throwable -> L84
            r3[r1] = r2     // Catch: java.lang.Throwable -> L84
            r0.invoke(r7, r3)     // Catch: java.lang.Throwable -> L84
            goto L9b
        L84:
            r7 = move-exception
            java.lang.String r7 = r7.getMessage()
            java.lang.StringBuilder r0 = new java.lang.StringBuilder
            java.lang.String r1 = "NearbyPeopleHook 滚动兜底失败: "
            r0.<init>(r1)
            java.lang.StringBuilder r7 = r0.append(r7)
            java.lang.String r7 = r7.toString()
            de.robv.android.xposed.XposedBridge.log(r7)
        L9b:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.NearbyPeopleHook.requestMoreUsers$lambda$13(java.lang.Object):void");
    }

    private final void forceRefreshNearbyList() {
        Method method;
        Object obj = nearbyPeopleFragment;
        if (obj == null) {
            return;
        }
        try {
            Object presenter = getPresenter(obj);
            if (presenter == null) {
                return;
            }
            applyLockedSortBy(presenter);
            Method[] methods = presenter.getClass().getMethods();
            Intrinsics.checkNotNullExpressionValue(methods, "getMethods(...)");
            Method[] methodArr = methods;
            int length = methodArr.length;
            int i = 0;
            while (true) {
                if (i >= length) {
                    method = null;
                    break;
                }
                method = methodArr[i];
                Method method2 = method;
                if (Intrinsics.areEqual(method2.getName(), "mo21652a") && method2.getParameterTypes().length == 1) {
                    break;
                } else {
                    i++;
                }
            }
            Method method3 = method;
            if (method3 != null) {
                method3.setAccessible(true);
                method3.invoke(presenter, null);
                XposedBridge.log("NearbyPeopleHook 已触发 Presenter.mo21652a(null) 强制刷新(" + sortModeText(lockedSortBy) + ")列表");
            }
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 强制刷新列表失败: " + th.getMessage());
        }
    }

    private final Object getPresenter(Object fragment) {
        try {
            return XposedHelpers.callMethod(fragment, "getPresenter", new Object[0]);
        } catch (Throwable unused) {
            return null;
        }
    }

    private final String resolveCurrentSortBy() {
        Object presenter;
        Object obj = nearbyPeopleFragment;
        if (obj == null || (presenter = getPresenter(obj)) == null) {
            return null;
        }
        try {
            Object objectField = XposedHelpers.getObjectField(presenter, "f104076j");
            if (objectField instanceof String) {
                return (String) objectField;
            }
            return null;
        } catch (Throwable unused) {
            return null;
        }
    }

    private final void applyLockedSortBy(Object presenter) {
        String str;
        if (presenter == null || (str = lockedSortBy) == null) {
            return;
        }
        try {
            XposedHelpers.setObjectField(presenter, "f104076j", str);
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 回填 sort_by 失败: " + th.getMessage());
        }
    }

    private final String sortModeText(String sortBy) {
        return Intrinsics.areEqual(sortBy, SORT_ONLINE) ? "在线" : Intrinsics.areEqual(sortBy, SORT_NEARBY) ? "附近" : "当前";
    }

    /* JADX WARN: Removed duplicated region for block: B:103:0x00b7  */
    /* JADX WARN: Removed duplicated region for block: B:108:0x00a4  */
    /* JADX WARN: Removed duplicated region for block: B:110:0x00a7  */
    /* JADX WARN: Removed duplicated region for block: B:44:0x00b4 A[Catch: all -> 0x0147, TryCatch #2 {all -> 0x0147, blocks: (B:3:0x0001, B:7:0x0006, B:11:0x001c, B:14:0x0026, B:16:0x002e, B:18:0x003b, B:20:0x003f, B:22:0x0049, B:24:0x0052, B:26:0x005c, B:28:0x0063, B:32:0x0066, B:34:0x006b, B:38:0x0089, B:42:0x00a8, B:44:0x00b4, B:47:0x00bb, B:50:0x00c2, B:51:0x00c7, B:53:0x00cd, B:61:0x00db, B:63:0x00e5, B:66:0x00ec, B:69:0x00f2, B:72:0x0102, B:74:0x0106, B:77:0x010f, B:88:0x0119, B:83:0x012e, B:105:0x0096), top: B:2:0x0001 }] */
    /* JADX WARN: Removed duplicated region for block: B:46:0x00ba A[ADDED_TO_REGION, RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:47:0x00bb A[Catch: all -> 0x0147, TryCatch #2 {all -> 0x0147, blocks: (B:3:0x0001, B:7:0x0006, B:11:0x001c, B:14:0x0026, B:16:0x002e, B:18:0x003b, B:20:0x003f, B:22:0x0049, B:24:0x0052, B:26:0x005c, B:28:0x0063, B:32:0x0066, B:34:0x006b, B:38:0x0089, B:42:0x00a8, B:44:0x00b4, B:47:0x00bb, B:50:0x00c2, B:51:0x00c7, B:53:0x00cd, B:61:0x00db, B:63:0x00e5, B:66:0x00ec, B:69:0x00f2, B:72:0x0102, B:74:0x0106, B:77:0x010f, B:88:0x0119, B:83:0x012e, B:105:0x0096), top: B:2:0x0001 }] */
    /* JADX WARN: Removed duplicated region for block: B:53:0x00cd A[Catch: all -> 0x0147, TRY_LEAVE, TryCatch #2 {all -> 0x0147, blocks: (B:3:0x0001, B:7:0x0006, B:11:0x001c, B:14:0x0026, B:16:0x002e, B:18:0x003b, B:20:0x003f, B:22:0x0049, B:24:0x0052, B:26:0x005c, B:28:0x0063, B:32:0x0066, B:34:0x006b, B:38:0x0089, B:42:0x00a8, B:44:0x00b4, B:47:0x00bb, B:50:0x00c2, B:51:0x00c7, B:53:0x00cd, B:61:0x00db, B:63:0x00e5, B:66:0x00ec, B:69:0x00f2, B:72:0x0102, B:74:0x0106, B:77:0x010f, B:88:0x0119, B:83:0x012e, B:105:0x0096), top: B:2:0x0001 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final int collectUsersFromAdapter() {
        /*
            Method dump skipped, instructions count: 351
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.NearbyPeopleHook.collectUsersFromAdapter():int");
    }

    private final int collectUsersFromPresenterCache() {
        Object presenter;
        Object obj = nearbyPeopleFragment;
        if (obj == null || (presenter = getPresenter(obj)) == null) {
            return 0;
        }
        try {
            Object objectField = XposedHelpers.getObjectField(presenter, "f104084r");
            List list = objectField instanceof List ? (List) objectField : null;
            if (list == null || list.isEmpty()) {
                return 0;
            }
            Iterator it = list.iterator();
            int i = 0;
            while (it.hasNext()) {
                Long extractUidFromPresenterItem = extractUidFromPresenterItem(it.next());
                if (extractUidFromPresenterItem != null) {
                    long longValue = extractUidFromPresenterItem.longValue();
                    String valueOf = String.valueOf(longValue);
                    Set<Long> set = visitedUids;
                    if (!set.contains(Long.valueOf(longValue))) {
                        boolean z = skipRecentlyVisited && isUserVisitedInLastHour(longValue);
                        boolean shouldSkipUser = SkipUsersHook.INSTANCE.shouldSkipUser(valueOf);
                        if (!z && !shouldSkipUser) {
                            set.add(Long.valueOf(longValue));
                            userQueue.add(Long.valueOf(longValue));
                            i++;
                        } else if (shouldSkipUser) {
                            XposedBridge.log("NearbyPeopleHook 跳过不想访问的用户: " + valueOf);
                        }
                    }
                }
            }
            return i;
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 从Presenter缓存读取用户失败: " + th.getMessage());
            return 0;
        }
    }

    private final Long extractUidFromPresenterItem(Object item) {
        String obj;
        Long longOrNull;
        try {
            Object objectField = XposedHelpers.getObjectField(item, "uid");
            if (objectField instanceof Long) {
                longOrNull = (Long) objectField;
            } else if (objectField instanceof Integer) {
                longOrNull = Long.valueOf(((Number) objectField).intValue());
            } else if (objectField instanceof String) {
                Intrinsics.checkNotNull(objectField);
                longOrNull = StringsKt.toLongOrNull((String) objectField);
            } else {
                if (objectField == null || (obj = objectField.toString()) == null) {
                    return null;
                }
                longOrNull = StringsKt.toLongOrNull(obj);
            }
            return longOrNull;
        } catch (Throwable unused) {
            return null;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void processUserQueue() {
        if (currentState != State.RUNNING) {
            return;
        }
        if (currentCount >= countTotal) {
            finishProcess();
            return;
        }
        LinkedList<Long> linkedList = userQueue;
        if (linkedList.isEmpty()) {
            if (currentCount >= countTotal) {
                finishProcess();
                return;
            } else {
                requestMoreAndCollect();
                return;
            }
        }
        Long poll = linkedList.poll();
        if (poll == null) {
            return;
        }
        ThreadsKt.thread$default(false, false, null, null, 0, new NearbyPeopleHook$processUserQueue$1(getBluedUserAPI(String.valueOf(poll.longValue())), getAuthHeaders()), 31, null);
    }

    private final void pauseProcess() {
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("暂停寻找");
        }
        XposedBridge.log("NearbyPeopleHook 暂停处理");
        currentState = State.PAUSED;
        handler.removeCallbacksAndMessages(null);
        applyStatusBarVisibility(true);
    }

    private final void resumeProcess() {
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("访问用户中...");
        }
        XposedBridge.log("NearbyPeopleHook 恢复处理");
        currentState = State.RUNNING;
        applyStatusBarVisibility(true);
        if (true ^ userQueue.isEmpty()) {
            processUserQueue();
        } else {
            collectAndProcess();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showRefreshReminder() {
        TextView textView = tvFindPeople;
        final Context context = textView != null ? textView.getContext() : null;
        if (context == null) {
            return;
        }
        TextView textView2 = tvFindPeople;
        if (textView2 != null) {
            final String str = "提醒：每访问60个用户需要返回身边列表等待刷新";
            textView2.post(new Runnable() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda5
                @Override // java.lang.Runnable
                public final void run() {
                    NearbyPeopleHook.showRefreshReminder$lambda$15(context, str);
                }
            });
        }
        XposedBridge.log("NearbyPeopleHook 提醒：每访问60个用户需要返回身边列表等待刷新");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showRefreshReminder$lambda$15(Context context, String msg) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(msg, "$msg");
        Toast.makeText(context, msg, 1).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void finishProcess() {
        if (currentState == State.COMPLETED) {
            return;
        }
        currentState = State.COMPLETED;
        handler.removeCallbacksAndMessages(null);
        userQueue.clear();
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("访问完成(" + currentCount + "/" + countTotal + ")");
        }
        XposedBridge.log("NearbyPeopleHook 访问完成，共访问 " + currentCount + "/" + countTotal + " 名用户");
        applyStatusBarVisibility(true);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void resetProcess() {
        XposedBridge.log("NearbyPeopleHook 重置处理");
        handler.removeCallbacksAndMessages(null);
        currentCount = 0;
        loadMoreRetryCount = 0;
        countTotal = 300;
        lockedSortBy = null;
        userQueue.clear();
        visitedUids.clear();
        currentState = State.IDLE;
        TextView textView = tvFindPeople;
        if (textView != null) {
            textView.setText("寻找目标");
        }
        TextView textView2 = tvCurrentUser;
        if (textView2 != null) {
            textView2.setText("等待访问");
        }
        TextView textView3 = tvCurrentUserInline;
        if (textView3 != null) {
            textView3.setText("等待访问");
        }
        applyStatusBarVisibility(false);
    }

    private final void applyStatusBarVisibility(final boolean active) {
        Context context;
        final TextView textView = tvCurrentUserInline;
        final TextView textView2 = tvCurrentUser;
        if (textView == null || (context = textView.getContext()) == null) {
            context = textView2 != null ? textView2.getContext() : null;
            if (context == null) {
                return;
            }
        }
        final boolean isFindTargetEnabled = isFindTargetEnabled(context);
        handler.post(new Runnable() { // from class: com.bood.hook.NearbyPeopleHook$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                NearbyPeopleHook.applyStatusBarVisibility$lambda$16(textView, isFindTargetEnabled, active, textView2);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void applyStatusBarVisibility$lambda$16(TextView textView, boolean z, boolean z2, TextView textView2) {
        if (textView != null) {
            textView.setVisibility((!z || z2) ? 8 : 0);
        }
        if (textView2 == null) {
            return;
        }
        textView2.setVisibility((z && z2) ? 0 : 8);
    }

    private final Map<String, String> getAuthHeaders() {
        LinkedHashMap linkedHashMap = new LinkedHashMap();
        String cachedToken = AutoVisitHook.INSTANCE.getCachedToken();
        if (cachedToken.length() > 0) {
            linkedHashMap.put("authorization", cachedToken);
        }
        linkedHashMap.put("user-agent", AutoVisitHook.INSTANCE.getCachedUserAgent());
        return linkedHashMap;
    }

    private final String getBluedUserAPI(String uid) {
        return "https://social.blued.cn/users/" + uid;
    }

    private final boolean isUserVisitedInLastHour(long uid) {
        int i;
        ensureVisitTimesLoaded();
        Long l = userVisitTimes.get(Long.valueOf(uid));
        if (l == null) {
            return false;
        }
        long longValue = l.longValue();
        if (Intrinsics.areEqual(skipTimeUnit, "day")) {
            i = skipTimeValue * 24;
        } else {
            i = skipTimeValue;
        }
        return System.currentTimeMillis() - longValue < ((long) ((i * 60) * 60)) * 1000;
    }

    private final void ensureVisitTimesLoaded() {
        if (visitTimesLoaded) {
            return;
        }
        visitTimesLoaded = true;
        loadVisitTimes();
    }

    private final void loadVisitTimes() {
        String str = "hour";
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return;
            }
            SharedPreferences sharedPreferences = currentApplication.getSharedPreferences("llhook_blued_local_v2", 0);
            skipRecentlyVisited = sharedPreferences.getBoolean(PREF_KEY_SKIP_RECENTLY, true);
            String string = sharedPreferences.getString(PREF_KEY_SKIP_TIME_UNIT, "hour");
            if (string != null) {
                str = string;
            }
            skipTimeUnit = str;
            skipTimeValue = sharedPreferences.getInt(PREF_KEY_SKIP_TIME_VALUE, 1);
            String string2 = sharedPreferences.getString(PREF_KEY_VISIT_TIMES, null);
            if (string2 != null) {
                JSONObject jSONObject = new JSONObject(string2);
                Iterator<String> keys = jSONObject.keys();
                while (keys.hasNext()) {
                    String next = keys.next();
                    Intrinsics.checkNotNull(next);
                    Long longOrNull = StringsKt.toLongOrNull(next);
                    if (longOrNull != null) {
                        userVisitTimes.put(Long.valueOf(longOrNull.longValue()), Long.valueOf(jSONObject.getLong(next)));
                    }
                }
            }
            XposedBridge.log("NearbyPeopleHook 加载访问记录: " + userVisitTimes.size() + "条, 跳过设置: skipRecentlyVisited=" + skipRecentlyVisited + ", skipTimeUnit=" + skipTimeUnit + ", skipTimeValue=" + skipTimeValue);
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 加载访问记录失败: " + th.getMessage());
        }
    }

    private final void saveVisitTimes() {
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return;
            }
            SharedPreferences sharedPreferences = currentApplication.getSharedPreferences("llhook_blued_local_v2", 0);
            sharedPreferences.edit().putBoolean(PREF_KEY_SKIP_RECENTLY, skipRecentlyVisited).putString(PREF_KEY_SKIP_TIME_UNIT, skipTimeUnit).putInt(PREF_KEY_SKIP_TIME_VALUE, skipTimeValue).apply();
            JSONObject jSONObject = new JSONObject();
            for (Map.Entry<Long, Long> entry : userVisitTimes.entrySet()) {
                jSONObject.put(String.valueOf(entry.getKey().longValue()), entry.getValue().longValue());
            }
            sharedPreferences.edit().putString(PREF_KEY_VISIT_TIMES, jSONObject.toString()).apply();
            XposedBridge.log("NearbyPeopleHook 保存访问记录: " + userVisitTimes.size() + "条");
        } catch (Throwable th) {
            XposedBridge.log("NearbyPeopleHook 保存访问记录失败: " + th.getMessage());
        }
    }

    public final void recordUserVisit(long uid) {
        userVisitTimes.put(Long.valueOf(uid), Long.valueOf(System.currentTimeMillis()));
        saveVisitTimes();
    }
}
