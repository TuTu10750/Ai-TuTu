package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.View;
import android.view.ViewGroup;
import android.widget.CompoundButton;
import android.widget.LinearLayout;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: ModuleSettingsHook.kt */
@Metadata(d1 = {"\u0000l\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010!\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010 \n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\b\n\u0002\u0010\u0007\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0006\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u000f\u001a\u00020\u0010H\u0003J\u0016\u0010\u0011\u001a\b\u0012\u0004\u0012\u00020\n0\u00122\u0006\u0010\r\u001a\u00020\u000eH\u0002J \u0010\u0013\u001a\u00020\u00142\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0015\u001a\u00020\u00142\u0006\u0010\u0016\u001a\u00020\u0017H\u0002J<\u0010\u0018\u001a\u00020\u00142\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0019\u001a\u00020\u00042\n\b\u0002\u0010\u001a\u001a\u0004\u0018\u00010\u00042\b\b\u0002\u0010\u001b\u001a\u00020\u00042\f\u0010\u001c\u001a\b\u0012\u0004\u0012\u00020\f0\u001dH\u0002J\u0010\u0010\u001e\u001a\u00020\n2\u0006\u0010\r\u001a\u00020\u000eH\u0002J>\u0010\u001f\u001a\u00020\u00142\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0019\u001a\u00020\u00042\u0006\u0010 \u001a\u00020\u00042\n\b\u0002\u0010\u001a\u001a\u0004\u0018\u00010\u00042\u0010\b\u0002\u0010!\u001a\n\u0012\u0004\u0012\u00020\f\u0018\u00010\u001dH\u0003JH\u0010\"\u001a\u00020\u00142\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0019\u001a\u00020\u00042\u0006\u0010 \u001a\u00020\u00042\n\b\u0002\u0010\u001a\u001a\u0004\u0018\u00010\u00042\f\u0010\u001c\u001a\b\u0012\u0004\u0012\u00020\f0\u001d2\f\u0010!\u001a\b\u0012\u0004\u0012\u00020\f0\u001dH\u0003J\u0018\u0010#\u001a\u00020\u00142\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0019\u001a\u00020\u0004H\u0002J\u0018\u0010$\u001a\u00020\u00172\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010%\u001a\u00020&H\u0002J\u0010\u0010'\u001a\u00020\u00172\u0006\u0010\u0015\u001a\u00020\u0014H\u0002J\u0012\u0010(\u001a\u0004\u0018\u00010\u00142\u0006\u0010)\u001a\u00020\u0010H\u0002J\u0010\u0010*\u001a\u00020\f2\u0006\u0010+\u001a\u00020,H\u0002J\u0010\u0010-\u001a\u00020\f2\u0006\u0010.\u001a\u00020/H\u0016J\u0010\u00100\u001a\u00020\u00072\u0006\u0010\r\u001a\u00020\u000eH\u0002J\u0010\u00101\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000eH\u0002J\u0010\u00102\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000eH\u0002J\u0010\u00103\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000eH\u0002J \u00104\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000e2\u0006\u0010\u0015\u001a\u00020\u00142\u0006\u0010\u0016\u001a\u00020\u0017H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0007X\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\b\u001a\b\u0012\u0004\u0012\u00020\n0\tX\u0082\u000e¢\u0006\u0002\n\u0000¨\u00065"}, d2 = {"Lcom/bood/hook/ModuleSettingsHook;", "Lcom/bood/hook/BaseHook;", "()V", "PREF_FLOATING_UI", "", "TAG", "expanded", "", "injectedViews", "", "Landroid/view/View;", "addModuleSettingEntry", "", "context", "Landroid/content/Context;", "rootView", "Landroid/view/ViewGroup;", "buildSettingItems", "", "createClickEntryView", "Landroid/widget/LinearLayout;", "container", "baseIndex", "", "createClickItem", "title", "description", "buttonLabel", "onClick", "Lkotlin/Function0;", "createDivider", "createSwitchItem", "prefKey", "onLongClick", "createSwitchItemWithClick", "createTextDivider", "dp2px", "dp", "", "findInsertIndex", "findSettingListContainer", "root", "hookSettingFragment", "classLoader", "Ljava/lang/ClassLoader;", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "isDarkMode", "performBackup", "performRestore", "performSyncChatRecords", "toggleSettingsItems", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ModuleSettingsHook implements BaseHook {
    private static final String PREF_FLOATING_UI = "switch_floating_ui";
    private static final String TAG = "llhook-ModuleSettings";
    private static boolean expanded;
    public static final ModuleSettingsHook INSTANCE = new ModuleSettingsHook();
    private static List<View> injectedViews = new ArrayList();

    private ModuleSettingsHook() {
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        ClassLoader classLoader = lpparam.classLoader;
        Intrinsics.checkNotNullExpressionValue(classLoader, "classLoader");
        hookSettingFragment(classLoader);
    }

    private final void hookSettingFragment(ClassLoader classLoader) {
        try {
            Class<?> loadClass = classLoader.loadClass(Config.TargetClasses.SETTING_FRAGMENT);
            try {
                Intrinsics.checkNotNull(loadClass);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ModuleSettingsHook$hookSettingFragment$1
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreateView") && findMethod.getParameterTypes().length == 3);
                    }
                }), ModuleSettingsHook$hookSettingFragment$2.INSTANCE);
                XposedBridge.log("llhook-ModuleSettings: SettingFragment.onCreateView hook 成功");
            } catch (Throwable th) {
                XposedBridge.log("llhook-ModuleSettings: hookSettingFragment 失败: " + th.getMessage());
            }
        } catch (Throwable unused) {
            XposedBridge.log("llhook-ModuleSettings: 未找到 SettingFragment: com.soft.blued.ui.setting.fragment.SettingFragment");
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void addModuleSettingEntry(Context context, ViewGroup rootView) {
        if (rootView.findViewWithTag("llhook_module_setting_entry") != null) {
            return;
        }
        LinearLayout findSettingListContainer = findSettingListContainer(rootView);
        if (findSettingListContainer == null) {
            XposedBridge.log("llhook-ModuleSettings: 未找到设置列表容器");
            return;
        }
        int findInsertIndex = findInsertIndex(findSettingListContainer);
        findSettingListContainer.addView(createClickEntryView(context, findSettingListContainer, findInsertIndex), findInsertIndex);
        XposedBridge.log("llhook-ModuleSettings: 模块设置入口添加成功（位置 " + findInsertIndex + "）");
    }

    static /* synthetic */ LinearLayout findSettingListContainer$find$default(ViewGroup viewGroup, int i, int i2, Object obj) {
        if ((i2 & 2) != 0) {
            i = 0;
        }
        return findSettingListContainer$find(viewGroup, i);
    }

    private static final LinearLayout findSettingListContainer$find(ViewGroup viewGroup, int i) {
        LinearLayout findSettingListContainer$find;
        if (i > 5) {
            return null;
        }
        int childCount = viewGroup.getChildCount();
        for (int i2 = 0; i2 < childCount; i2++) {
            View childAt = viewGroup.getChildAt(i2);
            if (childAt instanceof LinearLayout) {
                LinearLayout linearLayout = (LinearLayout) childAt;
                if (linearLayout.getChildCount() >= 3) {
                    String name = childAt.getClass().getName();
                    Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
                    if (!StringsKt.contains$default((CharSequence) name, (CharSequence) "ActionBar", false, 2, (Object) null)) {
                        return linearLayout;
                    }
                }
            }
            if ((childAt instanceof ViewGroup) && (findSettingListContainer$find = findSettingListContainer$find((ViewGroup) childAt, i + 1)) != null) {
                return findSettingListContainer$find;
            }
        }
        return null;
    }

    private final LinearLayout findSettingListContainer(ViewGroup root) {
        return findSettingListContainer$find$default(root, 0, 2, null);
    }

    private final int findInsertIndex(LinearLayout container) {
        int childCount = container.getChildCount();
        int i = 0;
        while (true) {
            if (i < childCount) {
                View childAt = container.getChildAt(i);
                if (childAt.getVisibility() == 0) {
                    int height = childAt.getHeight();
                    if ((1 <= height && height < 31) && !(childAt instanceof TextView)) {
                        return i;
                    }
                }
                i++;
            } else {
                int childCount2 = container.getChildCount();
                for (int i2 = 0; i2 < childCount2; i2++) {
                    View childAt2 = container.getChildAt(i2);
                    if (childAt2 instanceof LinearLayout) {
                        LinearLayout linearLayout = (LinearLayout) childAt2;
                        if (linearLayout.getOrientation() == 0 && linearLayout.getChildCount() >= 2) {
                            return i2;
                        }
                    }
                }
                return Math.min(1, container.getChildCount());
            }
        }
    }

    private final LinearLayout createClickEntryView(final Context context, final LinearLayout container, final int baseIndex) {
        int dp2px = dp2px(context, 15.0f);
        int dp2px2 = dp2px(context, 10.0f);
        boolean isDarkMode = isDarkMode(context);
        int parseColor = isDarkMode ? Color.parseColor("#1E1E1E") : -1;
        int parseColor2 = Color.parseColor(isDarkMode ? "#E0E0E0" : "#333333");
        int parseColor3 = Color.parseColor(isDarkMode ? "#888888" : "#999999");
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setTag("llhook_module_setting_entry");
        linearLayout.setOrientation(0);
        linearLayout.setGravity(16);
        linearLayout.setPadding(dp2px, dp2px2, dp2px, dp2px2);
        linearLayout.setBackgroundColor(parseColor);
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.setClickable(true);
        linearLayout.setFocusable(true);
        linearLayout.setLongClickable(true);
        TextView textView = new TextView(context);
        textView.setText("模块设置");
        textView.setTextSize(16.0f);
        textView.setTextColor(parseColor2);
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        linearLayout.addView(textView);
        TextView textView2 = new TextView(context);
        textView2.setText("🤺点击展开/收起");
        textView2.setTextSize(14.0f);
        textView2.setTextColor(parseColor3);
        linearLayout.addView(textView2);
        linearLayout.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda9
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ModuleSettingsHook.createClickEntryView$lambda$6$lambda$3(context, container, baseIndex, view);
            }
        });
        linearLayout.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda10
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean createClickEntryView$lambda$6$lambda$5;
                createClickEntryView$lambda$6$lambda$5 = ModuleSettingsHook.createClickEntryView$lambda$6$lambda$5(context, view);
                return createClickEntryView$lambda$6$lambda$5;
            }
        });
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createClickEntryView$lambda$6$lambda$3(Context context, LinearLayout container, int i, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(container, "$container");
        Activity activity = context instanceof Activity ? (Activity) context : null;
        if (activity != null) {
            FloatingUI.INSTANCE.checkAndShowGroupPrompt$app_release(activity);
        }
        ModuleSettingsHook moduleSettingsHook = INSTANCE;
        expanded = !expanded;
        moduleSettingsHook.toggleSettingsItems(context, container, i);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean createClickEntryView$lambda$6$lambda$5(Context context, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        final Activity activity = context instanceof Activity ? (Activity) context : null;
        if (activity == null) {
            return true;
        }
        new AlertDialog.Builder(activity).setTitle("重置加群提示").setMessage("将清除\"加群提示已弹过\"的标记，仅影响这一个标志位，不会丢失其他开关 / 定位等配置。\n\n下次点击悬浮窗或模块设置时会再次弹出加群提示。").setPositiveButton("重置", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda4
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                ModuleSettingsHook.createClickEntryView$lambda$6$lambda$5$lambda$4(activity, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createClickEntryView$lambda$6$lambda$5$lambda$4(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Toast.makeText(activity, FloatingUI.INSTANCE.resetGroupPrompted$app_release(activity) ? "已重置，下次点击会再次弹出加群提示" : "重置失败", 0).show();
    }

    private final void toggleSettingsItems(Context context, LinearLayout container, int baseIndex) {
        if (expanded) {
            injectedViews.clear();
            int i = baseIndex + 1;
            List<View> buildSettingItems = buildSettingItems(context);
            int i2 = 0;
            for (View view : buildSettingItems) {
                container.addView(view, i2 + i);
                injectedViews.add(view);
                i2++;
            }
            XposedBridge.log("llhook-ModuleSettings: 设置项已展开（" + buildSettingItems.size() + " 个 View）");
            return;
        }
        Iterator<View> it = injectedViews.iterator();
        while (it.hasNext()) {
            try {
                container.removeView(it.next());
            } catch (Throwable unused) {
            }
        }
        injectedViews.clear();
        XposedBridge.log("llhook-ModuleSettings: 设置项已收起");
    }

    private final List<View> buildSettingItems(final Context context) {
        ArrayList arrayList = new ArrayList();
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "辅助与净化"));
        arrayList.add(createSwitchItem$default(this, context, "隐藏\"发现\"Tab", "switch_hide_discover_tab", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "净化页面（含启动/信息流广告）", "switch_remove_ads", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "隐藏呼唤界面", "switch_hide_hello_layout", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "隐藏紫色推荐卡片", "switch_hide_purple_card", "隐藏App顶部弹出的紫色通话推荐卡片", null, 16, null));
        arrayList.add(createSwitchItem$default(this, context, "隐藏推荐直播", "switch_hide_recommend_view", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "隐藏语音聊天室", "switch_hide_voice_room", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "拦截直播请求", "switch_block_live", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "禁止事件日志跟踪", "switch_block_event_track", null, null, 24, null));
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "隐私与特权"));
        arrayList.add(createSwitchItem$default(this, context, "消息防撤回", "switch_anti_recall", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "闪照转照片", "switch_flash_photo", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "去除截屏限制", "switch_screenshot", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "悄悄查看", "switch_read_receipt", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "查看私密相册", "switch_private_photo", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "解锁本地VIP", "switch_local_vip", null, null, 24, null));
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "定位服务"));
        arrayList.add(createSwitchItem$default(this, context, "虚拟定位", "switch_virtual_location", "在悬浮窗底部打开地图选点，在主页刷新列表位置就会更新", null, 16, null));
        arrayList.add(createSwitchItem$default(this, context, "位置追踪", "switch_track", "位置入口在用户主页，单击/长按触发不同功能，计算速度快", null, 16, null));
        arrayList.add(createSwitchItem$default(this, context, "物理追踪", "switch_physical_track", "与上方功能二选一，使用方法同上。此方法可能更加稳定", null, 16, null));
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "风控控制"));
        arrayList.add(createSwitchItem$default(this, context, "伪装设备指纹", "switch_device_fake", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "清空返回值", "switch_device_empty", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "拦截机器码上传", "switch_device_intercept", null, null, 24, null));
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "其他功能"));
        arrayList.add(createSwitchItem$default(this, context, "悬浮窗", PREF_FLOATING_UI, null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "别想玩消失", "switch_no_disappear", "在\"消息\"界面顶部", null, 16, null));
        arrayList.add(createSwitchItem$default(this, context, "解除黑名单查看限制", "switch_blacklist_unlock", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "净化\"我的\"页面", "switch_clean_mine_page", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "移除VIP版块", "switch_hide_vip_section", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "长按\"我的\"跳转黑名单", "switch_blacklist_quick_jump", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "显示注册时间", "switch_show_register_time", null, null, 24, null));
        arrayList.add(createSwitchItem$default(this, context, "寻找目标", "switch_find_target", "在身边列表注入自动访问用户按钮，重启生效", null, 16, null));
        arrayList.add(createSwitchItemWithClick(context, "痒了也不找你", "switch_skip_users", "在他人主页点击🚫自动访问时跳过，点击设置显示方式，长按管理名单", new Function0<Unit>() { // from class: com.bood.hook.ModuleSettingsHook$buildSettingItems$1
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
                SkipUsersHook.INSTANCE.showModeDialog(context);
            }
        }, new Function0<Unit>() { // from class: com.bood.hook.ModuleSettingsHook$buildSettingItems$2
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
                SkipUsersHook.INSTANCE.showSkipListDialog(context);
            }
        }));
        arrayList.add(createDivider(context));
        arrayList.add(createTextDivider(context, "实验性"));
        arrayList.add(createSwitchItem$default(this, context, "稳定消息接收", "switch_stable_message", "优化心跳和重连机制，防止消息延迟;可能会产生反效果，测试中", null, 16, null));
        arrayList.add(createClickItem$default(this, context, "备份聊天记录", "该功能与APP自带备份的区别就是留存一份到本地，保存到下载目录", null, new Function0<Unit>() { // from class: com.bood.hook.ModuleSettingsHook$buildSettingItems$3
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
                ModuleSettingsHook.INSTANCE.performBackup(context);
            }
        }, 8, null));
        arrayList.add(createClickItem(context, "还原聊天记录", "从备份文件还原聊天记录到当前账号，不会覆盖现有消息", "还原 ▸", new Function0<Unit>() { // from class: com.bood.hook.ModuleSettingsHook$buildSettingItems$4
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
                ModuleSettingsHook.INSTANCE.performRestore(context);
            }
        }));
        arrayList.add(createClickItem(context, "同步聊天记录", "从服务器拉取最新的聊天记录，感觉收不到聊天消息时尝试触发", "同步 ▸", new Function0<Unit>() { // from class: com.bood.hook.ModuleSettingsHook$buildSettingItems$5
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
                ModuleSettingsHook.INSTANCE.performSyncChatRecords(context);
            }
        }));
        arrayList.add(createDivider(context));
        return arrayList;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void performBackup(final Context context) {
        Toast.makeText(context, "正在备份，请稍候...", 0).show();
        new Thread(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda13
            @Override // java.lang.Runnable
            public final void run() {
                ModuleSettingsHook.performBackup$lambda$9(context);
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performBackup$lambda$9(final Context context) {
        Intrinsics.checkNotNullParameter(context, "$context");
        try {
            final String backup = ChatBackupHelper.INSTANCE.backup(context);
            new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda6
                @Override // java.lang.Runnable
                public final void run() {
                    ModuleSettingsHook.performBackup$lambda$9$lambda$7(backup, context);
                }
            });
        } catch (Throwable th) {
            XposedBridge.log("llhook-ModuleSettings: 备份异常: " + th.getMessage());
            new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda7
                @Override // java.lang.Runnable
                public final void run() {
                    ModuleSettingsHook.performBackup$lambda$9$lambda$8(context, th);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performBackup$lambda$9$lambda$7(String str, Context context) {
        Intrinsics.checkNotNullParameter(context, "$context");
        if (str != null) {
            Toast.makeText(context, "备份成功！\n文件已保存到：\n" + str, 1).show();
        } else {
            Toast.makeText(context, "备份失败，请确保已登录且应用有存储权限", 1).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performBackup$lambda$9$lambda$8(Context context, Throwable e) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(context, "备份异常: " + e.getMessage(), 1).show();
    }

    private final View createDivider(Context context) {
        int parseColor = Color.parseColor(isDarkMode(context) ? "#2A2A2A" : "#F5F5F5");
        View view = new View(context);
        view.setBackgroundColor(parseColor);
        view.setLayoutParams(new LinearLayout.LayoutParams(-1, INSTANCE.dp2px(context, 10.0f)));
        return view;
    }

    private final LinearLayout createTextDivider(Context context, String title) {
        int dp2px = dp2px(context, 15.0f);
        boolean isDarkMode = isDarkMode(context);
        int parseColor = Color.parseColor(isDarkMode ? "#2A2A2A" : "#F5F5F5");
        int parseColor2 = Color.parseColor(isDarkMode ? "#888888" : "#999999");
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(0);
        linearLayout.setGravity(16);
        linearLayout.setBackgroundColor(parseColor);
        ModuleSettingsHook moduleSettingsHook = INSTANCE;
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, moduleSettingsHook.dp2px(context, 27.0f)));
        linearLayout.setPadding(dp2px, 0, moduleSettingsHook.dp2px(context, 10.0f), 0);
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(12.0f);
        textView.setTextColor(parseColor2);
        textView.setGravity(16);
        textView.setLayoutParams(new LinearLayout.LayoutParams(-2, moduleSettingsHook.dp2px(context, 45.0f)));
        linearLayout.addView(textView);
        return linearLayout;
    }

    static /* synthetic */ LinearLayout createSwitchItem$default(ModuleSettingsHook moduleSettingsHook, Context context, String str, String str2, String str3, Function0 function0, int i, Object obj) {
        return moduleSettingsHook.createSwitchItem(context, str, str2, (i & 8) != 0 ? null : str3, (i & 16) != 0 ? null : function0);
    }

    private final LinearLayout createSwitchItem(final Context context, String title, final String prefKey, String description, final Function0<Unit> onLongClick) {
        int dp2px = dp2px(context, 15.0f);
        int dp2px2 = dp2px(context, 10.0f);
        boolean isDarkMode = isDarkMode(context);
        int parseColor = isDarkMode ? Color.parseColor("#1E1E1E") : -1;
        int parseColor2 = Color.parseColor(isDarkMode ? "#E0E0E0" : "#333333");
        int parseColor3 = Color.parseColor(isDarkMode ? "#888888" : "#999999");
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(1);
        linearLayout.setBackgroundColor(parseColor);
        linearLayout.setPadding(dp2px, dp2px2, dp2px, dp2px2);
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.setClickable(false);
        linearLayout.setLongClickable(onLongClick != null);
        if (onLongClick != null) {
            linearLayout.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda2
                @Override // android.view.View.OnLongClickListener
                public final boolean onLongClick(View view) {
                    boolean createSwitchItem$lambda$14$lambda$13;
                    createSwitchItem$lambda$14$lambda$13 = ModuleSettingsHook.createSwitchItem$lambda$14$lambda$13(Function0.this, view);
                    return createSwitchItem$lambda$14$lambda$13;
                }
            });
        }
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(16.0f);
        textView.setTextColor(parseColor2);
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        linearLayout2.addView(textView);
        Switch r10 = new Switch(context);
        r10.setChecked(Config.INSTANCE.isFeatureEnabled(prefKey, context));
        r10.setClickable(true);
        r10.setFocusable(true);
        r10.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda3
            @Override // android.widget.CompoundButton.OnCheckedChangeListener
            public final void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                ModuleSettingsHook.createSwitchItem$lambda$18$lambda$17(prefKey, context, compoundButton, z);
            }
        });
        linearLayout2.addView(r10);
        linearLayout.addView(linearLayout2);
        if (description != null) {
            TextView textView2 = new TextView(context);
            textView2.setText(description);
            textView2.setTextSize(12.0f);
            textView2.setTextColor(parseColor3);
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
            layoutParams.topMargin = INSTANCE.dp2px(context, 4.0f);
            textView2.setLayoutParams(layoutParams);
            linearLayout.addView(textView2);
        }
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean createSwitchItem$lambda$14$lambda$13(Function0 function0, View view) {
        function0.invoke();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitchItem$lambda$18$lambda$17(String prefKey, Context context, CompoundButton compoundButton, boolean z) {
        Intrinsics.checkNotNullParameter(prefKey, "$prefKey");
        Intrinsics.checkNotNullParameter(context, "$context");
        Config.INSTANCE.setFeatureEnabled(prefKey, z, context);
    }

    static /* synthetic */ LinearLayout createSwitchItemWithClick$default(ModuleSettingsHook moduleSettingsHook, Context context, String str, String str2, String str3, Function0 function0, Function0 function02, int i, Object obj) {
        if ((i & 8) != 0) {
            str3 = null;
        }
        return moduleSettingsHook.createSwitchItemWithClick(context, str, str2, str3, function0, function02);
    }

    private final LinearLayout createSwitchItemWithClick(final Context context, String title, final String prefKey, String description, final Function0<Unit> onClick, final Function0<Unit> onLongClick) {
        int dp2px = dp2px(context, 15.0f);
        int dp2px2 = dp2px(context, 10.0f);
        boolean isDarkMode = isDarkMode(context);
        int parseColor = isDarkMode ? Color.parseColor("#1E1E1E") : -1;
        int parseColor2 = Color.parseColor(isDarkMode ? "#E0E0E0" : "#333333");
        int parseColor3 = Color.parseColor(isDarkMode ? "#888888" : "#999999");
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(1);
        linearLayout.setBackgroundColor(parseColor);
        linearLayout.setPadding(dp2px, dp2px2, dp2px, dp2px2);
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.setClickable(true);
        linearLayout.setLongClickable(true);
        linearLayout.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda15
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ModuleSettingsHook.createSwitchItemWithClick$lambda$23$lambda$21(Function0.this, view);
            }
        });
        linearLayout.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda16
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean createSwitchItemWithClick$lambda$23$lambda$22;
                createSwitchItemWithClick$lambda$23$lambda$22 = ModuleSettingsHook.createSwitchItemWithClick$lambda$23$lambda$22(Function0.this, view);
                return createSwitchItemWithClick$lambda$23$lambda$22;
            }
        });
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(16.0f);
        textView.setTextColor(parseColor2);
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        linearLayout2.addView(textView);
        Switch r10 = new Switch(context);
        r10.setChecked(Config.INSTANCE.isFeatureEnabled(prefKey, context));
        r10.setClickable(true);
        r10.setFocusable(true);
        r10.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda17
            @Override // android.widget.CompoundButton.OnCheckedChangeListener
            public final void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                ModuleSettingsHook.createSwitchItemWithClick$lambda$27$lambda$26(prefKey, context, compoundButton, z);
            }
        });
        linearLayout2.addView(r10);
        linearLayout.addView(linearLayout2);
        if (description != null) {
            TextView textView2 = new TextView(context);
            textView2.setText(description);
            textView2.setTextSize(12.0f);
            textView2.setTextColor(parseColor3);
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
            layoutParams.topMargin = INSTANCE.dp2px(context, 4.0f);
            textView2.setLayoutParams(layoutParams);
            linearLayout.addView(textView2);
        }
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitchItemWithClick$lambda$23$lambda$21(Function0 onClick, View view) {
        Intrinsics.checkNotNullParameter(onClick, "$onClick");
        onClick.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean createSwitchItemWithClick$lambda$23$lambda$22(Function0 onLongClick, View view) {
        Intrinsics.checkNotNullParameter(onLongClick, "$onLongClick");
        onLongClick.invoke();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitchItemWithClick$lambda$27$lambda$26(String prefKey, Context context, CompoundButton compoundButton, boolean z) {
        Intrinsics.checkNotNullParameter(prefKey, "$prefKey");
        Intrinsics.checkNotNullParameter(context, "$context");
        Config.INSTANCE.setFeatureEnabled(prefKey, z, context);
    }

    static /* synthetic */ LinearLayout createClickItem$default(ModuleSettingsHook moduleSettingsHook, Context context, String str, String str2, String str3, Function0 function0, int i, Object obj) {
        if ((i & 4) != 0) {
            str2 = null;
        }
        String str4 = str2;
        if ((i & 8) != 0) {
            str3 = "导出 ▸";
        }
        return moduleSettingsHook.createClickItem(context, str, str4, str3, function0);
    }

    private final LinearLayout createClickItem(Context context, String title, String description, String buttonLabel, final Function0<Unit> onClick) {
        int dp2px = dp2px(context, 15.0f);
        int dp2px2 = dp2px(context, 10.0f);
        boolean isDarkMode = isDarkMode(context);
        int parseColor = isDarkMode ? Color.parseColor("#1E1E1E") : -1;
        int parseColor2 = Color.parseColor(isDarkMode ? "#E0E0E0" : "#333333");
        int parseColor3 = Color.parseColor(isDarkMode ? "#888888" : "#999999");
        int parseColor4 = Color.parseColor("#4A90D9");
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(1);
        linearLayout.setBackgroundColor(parseColor);
        linearLayout.setPadding(dp2px, dp2px2, dp2px, dp2px2);
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.setClickable(true);
        linearLayout.setFocusable(true);
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(16.0f);
        textView.setTextColor(parseColor2);
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        linearLayout2.addView(textView);
        TextView textView2 = new TextView(context);
        textView2.setText(buttonLabel);
        textView2.setTextSize(14.0f);
        textView2.setTextColor(parseColor4);
        ModuleSettingsHook moduleSettingsHook = INSTANCE;
        int dp2px3 = moduleSettingsHook.dp2px(context, 8.0f);
        int dp2px4 = moduleSettingsHook.dp2px(context, 4.0f);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(0);
        gradientDrawable.setStroke(moduleSettingsHook.dp2px(context, 1.0f), parseColor4);
        gradientDrawable.setCornerRadius(moduleSettingsHook.dp2px(context, 6.0f));
        textView2.setBackground(gradientDrawable);
        textView2.setPadding(dp2px3, dp2px4, dp2px3, dp2px4);
        linearLayout2.addView(textView2);
        linearLayout.addView(linearLayout2);
        if (description != null) {
            TextView textView3 = new TextView(context);
            textView3.setText(description);
            textView3.setTextSize(12.0f);
            textView3.setTextColor(parseColor3);
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
            layoutParams.topMargin = moduleSettingsHook.dp2px(context, 4.0f);
            textView3.setLayoutParams(layoutParams);
            linearLayout.addView(textView3);
        }
        linearLayout.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda14
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ModuleSettingsHook.createClickItem$lambda$37$lambda$36(Function0.this, view);
            }
        });
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createClickItem$lambda$37$lambda$36(Function0 onClick, View view) {
        Intrinsics.checkNotNullParameter(onClick, "$onClick");
        onClick.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void performSyncChatRecords(final Context context) {
        Toast.makeText(context, "开始同步聊天记录...", 0).show();
        new Thread(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda5
            @Override // java.lang.Runnable
            public final void run() {
                ModuleSettingsHook.performSyncChatRecords$lambda$39(context);
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performSyncChatRecords$lambda$39(final Context context) {
        Intrinsics.checkNotNullParameter(context, "$context");
        try {
            SyncHistoryHook.INSTANCE.syncAllMessages();
        } catch (Throwable th) {
            XposedBridge.log("llhook-ModuleSettings: 同步聊天记录异常: " + th.getMessage());
            new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda0
                @Override // java.lang.Runnable
                public final void run() {
                    ModuleSettingsHook.performSyncChatRecords$lambda$39$lambda$38(context, th);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performSyncChatRecords$lambda$39$lambda$38(Context context, Throwable e) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(context, "同步异常: " + e.getMessage(), 1).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void performRestore(final Context context) {
        new AlertDialog.Builder(context).setTitle("还原聊天记录").setMessage("将从备份目录还原聊天记录到当前账号。\n\n注意：此操作不会覆盖现有消息，只会添加缺失的消息。确认还原？").setPositiveButton("确认还原", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda1
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                ModuleSettingsHook.performRestore$lambda$43(context, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performRestore$lambda$43(final Context context, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Toast.makeText(context, "正在还原，请稍候...", 0).show();
        new Thread(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda8
            @Override // java.lang.Runnable
            public final void run() {
                ModuleSettingsHook.performRestore$lambda$43$lambda$42(context);
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performRestore$lambda$43$lambda$42(final Context context) {
        Intrinsics.checkNotNullParameter(context, "$context");
        try {
            final String restore$default = ChatBackupHelper.restore$default(ChatBackupHelper.INSTANCE, context, null, 2, null);
            new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda11
                @Override // java.lang.Runnable
                public final void run() {
                    ModuleSettingsHook.performRestore$lambda$43$lambda$42$lambda$40(restore$default, context);
                }
            });
        } catch (Throwable th) {
            XposedBridge.log("llhook-ModuleSettings: 还原异常: " + th.getMessage());
            new Handler(Looper.getMainLooper()).post(new Runnable() { // from class: com.bood.hook.ModuleSettingsHook$$ExternalSyntheticLambda12
                @Override // java.lang.Runnable
                public final void run() {
                    ModuleSettingsHook.performRestore$lambda$43$lambda$42$lambda$41(context, th);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performRestore$lambda$43$lambda$42$lambda$40(String str, Context context) {
        Intrinsics.checkNotNullParameter(context, "$context");
        if (str != null) {
            Toast.makeText(context, "还原完成！\n文件：" + str, 1).show();
        } else {
            Toast.makeText(context, "还原失败，请确保已登录且存在备份文件", 1).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void performRestore$lambda$43$lambda$42$lambda$41(Context context, Throwable e) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(context, "还原异常: " + e.getMessage(), 1).show();
    }

    private final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
