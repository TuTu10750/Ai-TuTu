package com.bood.hook;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.res.Resources;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.text.TextUtils;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.util.Iterator;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;
import kotlin.text.StringsKt;

/* compiled from: ProfileHook.kt */
@Metadata(d1 = {"\u0000f\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u0000\n\u0002\b\u0006\n\u0002\u0010\u000b\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\"\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\b\u0010\t\u001a\u0004\u0018\u00010\n2\u0006\u0010\u000b\u001a\u00020\u0006H\u0002J\u0018\u0010\f\u001a\u00020\r2\u0006\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\u0011H\u0002J\u0018\u0010\u0012\u001a\u00020\r2\u0006\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\u0011H\u0002J\u0018\u0010\u0013\u001a\u00020\u00062\u0006\u0010\u0014\u001a\u00020\u00152\u0006\u0010\u0016\u001a\u00020\u0006H\u0002J\u001a\u0010\u0017\u001a\u0004\u0018\u00010\n2\u0006\u0010\u0018\u001a\u00020\b2\u0006\u0010\u0014\u001a\u00020\u0015H\u0002J(\u0010\u0019\u001a\u0012\u0012\u0004\u0012\u00020\b\u0012\u0006\u0012\u0004\u0018\u00010\b\u0018\u00010\u001a2\u0006\u0010\u0018\u001a\u00020\b2\u0006\u0010\u0014\u001a\u00020\u0015H\u0002J\u0010\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\u001d\u001a\u00020\u001eH\u0002J\u0010\u0010\u001f\u001a\u00020\u001c2\u0006\u0010\u001d\u001a\u00020\u001eH\u0016J\u001a\u0010 \u001a\u00020\u001c2\u0006\u0010!\u001a\u00020\"2\b\u0010\u0010\u001a\u0004\u0018\u00010\u0011H\u0002J\u0018\u0010#\u001a\u00020\u001c2\u0006\u0010$\u001a\u00020\"2\u0006\u0010!\u001a\u00020\"H\u0002J \u0010%\u001a\u00020\u001c2\u0006\u0010&\u001a\u00020\"2\u0006\u0010'\u001a\u00020\u00112\u0006\u0010\u0016\u001a\u00020\u0006H\u0002J \u0010(\u001a\u00020)2\u0006\u0010\u0018\u001a\u00020\b2\u0006\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\u0011H\u0002J \u0010*\u001a\u00020)2\u0006\u0010\u0018\u001a\u00020\b2\u0006\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\u0011H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006+"}, d2 = {"Lcom/bood/hook/ProfileHook;", "Lcom/bood/hook/BaseHook;", "()V", "mainHandler", "Landroid/os/Handler;", "computeStartInParent", "", "parent", "Landroid/view/ViewGroup;", "anchor", "Landroid/view/View;", "fallback", "createRegTimeView", "Landroid/widget/TextView;", "activity", "Landroid/app/Activity;", "regTimeText", "", "createRegTimeViewLight", "dp", "context", "Landroid/content/Context;", "value", "findOuterCardAnchor", "rootView", "findProfileCardContainer", "Lkotlin/Pair;", "hookDataAndUI", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "injectProfileButtons", "fragmentInstance", "", "processAndInject", "userInfoEntity", "setConstraintField", "lp", "fieldName", "tryInjectIntoBasicInfoRoot", "", "tryInjectIntoSignCard", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ProfileHook implements BaseHook {
    public static final ProfileHook INSTANCE = new ProfileHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private ProfileHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookDataAndUI(lpparam);
    }

    private final void hookDataAndUI(XC_LoadPackage.LoadPackageParam lpparam) {
        final String str = "com.blued.android.module.common.user.model.UserInfoEntity";
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
            try {
                XposedHelpers.findAndHookMethod(loadClass, "c", new Object[]{lpparam.classLoader.loadClass("com.blued.android.module.common.user.model.UserInfoEntity"), new XC_MethodHook() { // from class: com.bood.hook.ProfileHook$hookDataAndUI$1
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        super.afterHookedMethod(param);
                        ProfileHook profileHook = ProfileHook.INSTANCE;
                        Object obj = param.args[0];
                        Intrinsics.checkNotNullExpressionValue(obj, "get(...)");
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        profileHook.processAndInject(obj, thisObject);
                    }
                }});
            } catch (Throwable th) {
                Log.e("ProfileHook", "方式1(精确c)失败: " + th.getMessage());
            }
            try {
                XposedBridge.hookAllMethods(loadClass, "c", new XC_MethodHook() { // from class: com.bood.hook.ProfileHook$hookDataAndUI$2
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        super.afterHookedMethod(param);
                        Object[] args = param.args;
                        Intrinsics.checkNotNullExpressionValue(args, "args");
                        if (!(args.length == 0)) {
                            ProfileHook profileHook = ProfileHook.INSTANCE;
                            Object obj = param.args[0];
                            Intrinsics.checkNotNullExpressionValue(obj, "get(...)");
                            Object thisObject = param.thisObject;
                            Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                            profileHook.processAndInject(obj, thisObject);
                        }
                    }
                });
            } catch (Throwable unused) {
            }
            try {
                Method[] declaredMethods = loadClass.getDeclaredMethods();
                Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
                for (Method method : declaredMethods) {
                    try {
                        XposedBridge.hookMethod(method, new XC_MethodHook() { // from class: com.bood.hook.ProfileHook$hookDataAndUI$3
                            protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                                Intrinsics.checkNotNullParameter(param, "param");
                                super.afterHookedMethod(param);
                                Object[] args = param.args;
                                Intrinsics.checkNotNullExpressionValue(args, "args");
                                for (Object obj : args) {
                                    if (obj != null && Intrinsics.areEqual(obj.getClass().getName(), str)) {
                                        ProfileHook profileHook = ProfileHook.INSTANCE;
                                        Object thisObject = param.thisObject;
                                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                                        profileHook.processAndInject(obj, thisObject);
                                        return;
                                    }
                                }
                            }
                        });
                    } catch (Exception unused2) {
                    }
                }
            } catch (Throwable unused3) {
            }
        } catch (Throwable th2) {
            Log.e("ProfileHook", "总异常: " + th2.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:11:0x002b A[Catch: Exception -> 0x00da, TryCatch #0 {Exception -> 0x00da, blocks: (B:7:0x0020, B:11:0x002b, B:13:0x0035, B:16:0x003c, B:18:0x004b, B:19:0x004f, B:21:0x00cd, B:44:0x00b9, B:25:0x0058, B:27:0x0062, B:29:0x006c, B:31:0x007a, B:32:0x007e, B:35:0x0089, B:37:0x008f, B:39:0x0099), top: B:6:0x0020, inners: #1 }] */
    /* JADX WARN: Removed duplicated region for block: B:9:0x002a A[RETURN] */
    /* JADX WARN: Type inference failed for: r10v18, types: [T, java.lang.String] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void processAndInject(java.lang.Object r10, final java.lang.Object r11) {
        /*
            Method dump skipped, instructions count: 243
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ProfileHook.processAndInject(java.lang.Object, java.lang.Object):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void processAndInject$lambda$0(Object fragmentInstance, Ref.ObjectRef regTimeText) {
        Intrinsics.checkNotNullParameter(fragmentInstance, "$fragmentInstance");
        Intrinsics.checkNotNullParameter(regTimeText, "$regTimeText");
        try {
            INSTANCE.injectProfileButtons(fragmentInstance, (String) regTimeText.element);
        } catch (Exception e) {
            Log.e("ProfileHook", "注入失败: " + e.getMessage());
        }
    }

    private final void injectProfileButtons(Object fragmentInstance, String regTimeText) {
        final ViewGroup viewGroup;
        ViewGroup viewGroup2;
        View findViewWithTag;
        try {
            Object objectField = XposedHelpers.getObjectField(fragmentInstance, "b");
            viewGroup = objectField instanceof ViewGroup ? (ViewGroup) objectField : null;
        } catch (Exception unused) {
            viewGroup = null;
        }
        if (viewGroup == null) {
            return;
        }
        Context context = viewGroup.getContext();
        final Activity activity = context instanceof Activity ? (Activity) context : null;
        if (activity == null) {
            return;
        }
        String str = regTimeText;
        if (!TextUtils.isEmpty(str)) {
            Intrinsics.checkNotNull(regTimeText);
            if (tryInjectIntoBasicInfoRoot(viewGroup, activity, regTimeText)) {
                View findViewWithTag2 = viewGroup.findViewWithTag("ProfileBtnsTag");
                if (findViewWithTag2 != null) {
                    ViewParent parent = findViewWithTag2.getParent();
                    ViewGroup viewGroup3 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
                    if (viewGroup3 != null) {
                        viewGroup3.removeView(findViewWithTag2);
                    }
                }
                try {
                    int identifier = activity.getResources().getIdentifier("cl_userinfo_sign_all", "id", activity.getPackageName());
                    if (identifier != 0) {
                        View findViewById = viewGroup.findViewById(identifier);
                        ViewGroup viewGroup4 = findViewById instanceof ViewGroup ? (ViewGroup) findViewById : null;
                        if (viewGroup4 == null || (findViewWithTag = viewGroup4.findViewWithTag("RegTimeTag")) == null) {
                            return;
                        }
                        ViewParent parent2 = findViewWithTag.getParent();
                        viewGroup2 = parent2 instanceof ViewGroup ? (ViewGroup) parent2 : null;
                        if (viewGroup2 != null) {
                            viewGroup2.removeView(findViewWithTag);
                            return;
                        }
                        return;
                    }
                    return;
                } catch (Throwable unused2) {
                    return;
                }
            }
        }
        if (!TextUtils.isEmpty(str)) {
            Intrinsics.checkNotNull(regTimeText);
            if (tryInjectIntoSignCard(viewGroup, activity, regTimeText)) {
                View findViewWithTag3 = viewGroup.findViewWithTag("ProfileBtnsTag");
                if (findViewWithTag3 != null) {
                    ViewParent parent3 = findViewWithTag3.getParent();
                    viewGroup2 = parent3 instanceof ViewGroup ? (ViewGroup) parent3 : null;
                    if (viewGroup2 != null) {
                        viewGroup2.removeView(findViewWithTag3);
                        return;
                    }
                    return;
                }
                return;
            }
        }
        View findViewWithTag4 = viewGroup.findViewWithTag("ProfileBtnsTag");
        if (findViewWithTag4 != null) {
            ViewParent parent4 = findViewWithTag4.getParent();
            viewGroup2 = parent4 instanceof ViewGroup ? (ViewGroup) parent4 : null;
            if (viewGroup2 != null) {
                viewGroup2.removeView(findViewWithTag4);
            }
        }
        Context context2 = activity;
        final Pair<ViewGroup, ViewGroup> findProfileCardContainer = findProfileCardContainer(viewGroup, context2);
        final LinearLayout linearLayout = new LinearLayout(context2);
        linearLayout.setTag("ProfileBtnsTag");
        linearLayout.setOrientation(0);
        linearLayout.setGravity(16);
        if (!TextUtils.isEmpty(str)) {
            Intrinsics.checkNotNull(regTimeText);
            TextView createRegTimeView = createRegTimeView(activity, regTimeText);
            createRegTimeView.setLayoutParams(new LinearLayout.LayoutParams(-2, -2));
            linearLayout.addView(createRegTimeView);
        }
        if (findProfileCardContainer != null) {
            final ViewGroup first = findProfileCardContainer.getFirst();
            linearLayout.setLayoutParams(new FrameLayout.LayoutParams(-2, -2));
            first.addView(linearLayout);
            first.post(new Runnable() { // from class: com.bood.hook.ProfileHook$$ExternalSyntheticLambda1
                @Override // java.lang.Runnable
                public final void run() {
                    ProfileHook.injectProfileButtons$lambda$8(viewGroup, activity, first, linearLayout, findProfileCardContainer);
                }
            });
            return;
        }
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(-2, -2);
        layoutParams.gravity = 8388691;
        layoutParams.bottomMargin = 40;
        layoutParams.setMarginStart(16);
        linearLayout.setLayoutParams(layoutParams);
        viewGroup.addView(linearLayout);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectProfileButtons$lambda$8(ViewGroup rootView, Activity activity, ViewGroup overlayParent, LinearLayout btnRow, Pair pair) {
        Intrinsics.checkNotNullParameter(rootView, "$rootView");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(overlayParent, "$overlayParent");
        Intrinsics.checkNotNullParameter(btnRow, "$btnRow");
        ProfileHook profileHook = INSTANCE;
        Activity activity2 = activity;
        int computeStartInParent = profileHook.computeStartInParent(overlayParent, profileHook.findOuterCardAnchor(rootView, activity2), profileHook.dp(activity2, 15));
        ViewGroup.LayoutParams layoutParams = btnRow.getLayoutParams();
        FrameLayout.LayoutParams layoutParams2 = layoutParams instanceof FrameLayout.LayoutParams ? (FrameLayout.LayoutParams) layoutParams : null;
        if (layoutParams2 != null) {
            layoutParams2.gravity = 8388659;
            layoutParams2.topMargin = 8;
        }
        btnRow.setX(computeStartInParent);
        btnRow.bringToFront();
        btnRow.requestLayout();
        int measuredHeight = btnRow.getMeasuredHeight();
        if (measuredHeight > 0) {
            ViewGroup viewGroup = (ViewGroup) pair.getSecond();
            if (viewGroup != null) {
                viewGroup.setPadding(0, measuredHeight + 8, 0, 0);
            }
            ViewGroup viewGroup2 = (ViewGroup) pair.getSecond();
            if (viewGroup2 != null) {
                viewGroup2.invalidate();
            }
            ViewGroup viewGroup3 = (ViewGroup) pair.getSecond();
            if (viewGroup3 != null) {
                viewGroup3.requestLayout();
            }
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r7v15, types: [android.view.ViewGroup$LayoutParams] */
    private final boolean tryInjectIntoBasicInfoRoot(ViewGroup rootView, Activity activity, String regTimeText) {
        boolean z;
        int identifier;
        View findViewWithTag;
        try {
            Resources resources = activity.getResources();
            String packageName = activity.getPackageName();
            int identifier2 = resources.getIdentifier("rl_basic_info_root", "id", packageName);
            if (identifier2 == 0) {
                Log.e("ProfileHook", "tryInjectIntoBasicInfoRoot: rl_basic_info_root id 未找到");
                return false;
            }
            View findViewById = rootView.findViewById(identifier2);
            if (findViewById == null) {
                ProfileHook profileHook = this;
                Log.e("ProfileHook", "tryInjectIntoBasicInfoRoot: 未找到 rl_basic_info_root view");
                return false;
            }
            ViewParent parent = findViewById.getParent();
            ViewGroup viewGroup = parent instanceof ViewGroup ? (ViewGroup) parent : null;
            if (viewGroup == null) {
                return false;
            }
            String name = viewGroup.getClass().getName();
            Intrinsics.checkNotNull(name);
            try {
                try {
                    if (!StringsKt.contains$default((CharSequence) name, (CharSequence) "ConstraintLayout", false, 2, (Object) null)) {
                        Log.e("ProfileHook", "tryInjectIntoBasicInfoRoot: 父容器不是 ConstraintLayout，而是 " + name);
                        return false;
                    }
                    View findViewWithTag2 = viewGroup.findViewWithTag("RegTimeTag");
                    if (findViewWithTag2 != null) {
                        ViewParent parent2 = findViewWithTag2.getParent();
                        ViewGroup viewGroup2 = parent2 instanceof ViewGroup ? (ViewGroup) parent2 : null;
                        if (viewGroup2 != null) {
                            viewGroup2.removeView(findViewWithTag2);
                        }
                    }
                    ViewGroup viewGroup3 = findViewById instanceof ViewGroup ? (ViewGroup) findViewById : null;
                    if (viewGroup3 != null && (findViewWithTag = viewGroup3.findViewWithTag("RegTimeTag")) != null) {
                        ViewParent parent3 = findViewWithTag.getParent();
                        ViewGroup viewGroup4 = parent3 instanceof ViewGroup ? (ViewGroup) parent3 : null;
                        if (viewGroup4 != null) {
                            viewGroup4.removeView(findViewWithTag);
                        }
                    }
                    TextView createRegTimeViewLight = createRegTimeViewLight(activity, regTimeText);
                    createRegTimeViewLight.setId(View.generateViewId());
                    ClassLoader classLoader = viewGroup.getClass().getClassLoader();
                    Class<?> loadClass = classLoader != null ? classLoader.loadClass("androidx.constraintlayout.widget.ConstraintLayout$LayoutParams") : null;
                    if (loadClass == null) {
                        return false;
                    }
                    try {
                        Class<?>[] clsArr = new Class[2];
                        clsArr[0] = Integer.TYPE;
                        clsArr[1] = Integer.TYPE;
                        Constructor<?> constructor = loadClass.getConstructor(clsArr);
                        Object[] objArr = new Object[2];
                        try {
                            objArr[0] = -2;
                            objArr[1] = -2;
                            Object newInstance = constructor.newInstance(objArr);
                            Intrinsics.checkNotNull(newInstance, "null cannot be cast to non-null type android.view.ViewGroup.LayoutParams");
                            ViewGroup.LayoutParams layoutParams = (ViewGroup.LayoutParams) newInstance;
                            setConstraintField(layoutParams, "topToBottom", findViewById.getId());
                            setConstraintField(layoutParams, "startToStart", findViewById.getId());
                            setConstraintField(layoutParams, "leftToLeft", findViewById.getId());
                            ((ViewGroup.MarginLayoutParams) layoutParams).topMargin = dp(activity, 4);
                            viewGroup.addView(createRegTimeViewLight, layoutParams);
                            createRegTimeViewLight.bringToFront();
                            try {
                                identifier = resources.getIdentifier("fl_buttons", "id", packageName);
                            } catch (Throwable th) {
                                th = th;
                                z = false;
                            }
                            if (identifier != 0) {
                                View findViewById2 = viewGroup.findViewById(identifier);
                                ViewGroup.MarginLayoutParams layoutParams2 = findViewById2 != null ? findViewById2.getLayoutParams() : null;
                                if (layoutParams2 != null) {
                                    String name2 = layoutParams2.getClass().getName();
                                    Intrinsics.checkNotNullExpressionValue(name2, "getName(...)");
                                    z = false;
                                    try {
                                        if (StringsKt.contains$default((CharSequence) name2, (CharSequence) "ConstraintLayout$LayoutParams", false, 2, (Object) null)) {
                                            setConstraintField(layoutParams2, "topToBottom", createRegTimeViewLight.getId());
                                            ViewGroup.MarginLayoutParams marginLayoutParams = layoutParams2 instanceof ViewGroup.MarginLayoutParams ? layoutParams2 : null;
                                            if (marginLayoutParams != null) {
                                                marginLayoutParams.topMargin = dp(activity, 6);
                                            }
                                            findViewById2.setLayoutParams(layoutParams2);
                                        }
                                    } catch (Throwable th2) {
                                        th = th2;
                                        try {
                                            Log.e("ProfileHook", "重连 fl_buttons 约束失败: " + th.getMessage());
                                            viewGroup.requestLayout();
                                            return true;
                                        } catch (Throwable th3) {
                                            th = th3;
                                            Log.e("ProfileHook", "tryInjectIntoBasicInfoRoot 失败: " + th.getMessage());
                                            return z;
                                        }
                                    }
                                    viewGroup.requestLayout();
                                    return true;
                                }
                            }
                            z = false;
                            viewGroup.requestLayout();
                            return true;
                        } catch (Throwable th4) {
                            th = th4;
                            z = false;
                        }
                    } catch (Throwable th5) {
                        th = th5;
                        z = false;
                    }
                } catch (Throwable th6) {
                    th = th6;
                    z = false;
                }
            } catch (Throwable th7) {
                th = th7;
                z = false;
            }
        } catch (Throwable th8) {
            th = th8;
            z = false;
        }
    }

    private final void setConstraintField(Object lp, String fieldName, int value) {
        try {
            lp.getClass().getField(fieldName).setInt(lp, value);
        } catch (NoSuchFieldException unused) {
        } catch (Throwable th) {
            Log.e("ProfileHook", "setConstraintField(" + fieldName + ") 失败: " + th.getMessage());
        }
    }

    private final TextView createRegTimeViewLight(final Activity activity, final String regTimeText) {
        Activity activity2 = activity;
        TextView textView = new TextView(activity2);
        textView.setTag("RegTimeTag");
        textView.setText("注册时间：" + regTimeText);
        textView.setTextSize(11.0f);
        textView.setTextColor(Color.parseColor("#CCFFFFFF"));
        textView.setGravity(17);
        ProfileHook profileHook = INSTANCE;
        textView.setPadding(profileHook.dp(activity2, 2), 0, profileHook.dp(activity2, 2), 0);
        textView.setBackgroundColor(Color.parseColor("#1AFFFFFF"));
        textView.setMaxLines(1);
        textView.setLayoutParams(new ViewGroup.LayoutParams(-2, profileHook.dp(activity2, 18)));
        textView.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ProfileHook$$ExternalSyntheticLambda0
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ProfileHook.createRegTimeViewLight$lambda$14$lambda$13(activity, regTimeText, view);
            }
        });
        return textView;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createRegTimeViewLight$lambda$14$lambda$13(Activity activity, String regTimeText, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(regTimeText, "$regTimeText");
        try {
            Object systemService = activity.getSystemService("clipboard");
            ClipboardManager clipboardManager = systemService instanceof ClipboardManager ? (ClipboardManager) systemService : null;
            if (clipboardManager != null) {
                clipboardManager.setPrimaryClip(ClipData.newPlainText("注册时间", regTimeText));
            }
            Toast.makeText(activity, "已复制: " + regTimeText, 0).show();
        } catch (Exception unused) {
        }
    }

    private final boolean tryInjectIntoSignCard(ViewGroup rootView, Activity activity, String regTimeText) {
        View findViewById;
        try {
            Resources resources = activity.getResources();
            String packageName = activity.getPackageName();
            int identifier = resources.getIdentifier("cl_userinfo_sign_all", "id", packageName);
            int identifier2 = resources.getIdentifier("flow_userinfo_tags1", "id", packageName);
            if (identifier != 0 && identifier2 != 0) {
                View findViewById2 = rootView.findViewById(identifier);
                ConstraintLayout constraintLayout = findViewById2 instanceof ConstraintLayout ? (ConstraintLayout) findViewById2 : null;
                if (constraintLayout == null || (findViewById = rootView.findViewById(identifier2)) == null) {
                    return false;
                }
                View findViewWithTag = constraintLayout.findViewWithTag("RegTimeTag");
                if (findViewWithTag != null) {
                    ViewParent parent = findViewWithTag.getParent();
                    ViewGroup viewGroup = parent instanceof ViewGroup ? (ViewGroup) parent : null;
                    if (viewGroup != null) {
                        viewGroup.removeView(findViewWithTag);
                    }
                }
                TextView createRegTimeView = createRegTimeView(activity, regTimeText);
                createRegTimeView.setId(View.generateViewId());
                ConstraintLayout.LayoutParams layoutParams = new ConstraintLayout.LayoutParams(-1, -2);
                layoutParams.topToBottom = findViewById.getId();
                layoutParams.startToStart = 0;
                layoutParams.endToEnd = 0;
                layoutParams.topMargin = INSTANCE.dp(activity, 8);
                constraintLayout.addView(createRegTimeView, layoutParams);
                return true;
            }
            return false;
        } catch (Throwable th) {
            Log.e("ProfileHook", "tryInjectIntoSignCard 失败: " + th.getMessage());
            return false;
        }
    }

    private final TextView createRegTimeView(final Activity activity, final String regTimeText) {
        boolean z = (activity.getResources().getConfiguration().uiMode & 48) == 32;
        int parseColor = Color.parseColor(z ? "#BBBBBB" : "#999999");
        int parseColor2 = Color.parseColor(z ? "#2A2A2A" : "#F5F5F5");
        Activity activity2 = activity;
        TextView textView = new TextView(activity2);
        textView.setTag("RegTimeTag");
        textView.setText("注册时间：" + regTimeText);
        textView.setTextSize(12.0f);
        textView.setTextColor(parseColor);
        textView.setGravity(8388627);
        ProfileHook profileHook = INSTANCE;
        textView.setPadding(profileHook.dp(activity2, 10), profileHook.dp(activity2, 6), profileHook.dp(activity2, 10), profileHook.dp(activity2, 6));
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(parseColor2);
        gradientDrawable.setCornerRadius(profileHook.dp(activity2, 6));
        textView.setBackground(gradientDrawable);
        textView.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ProfileHook$$ExternalSyntheticLambda3
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ProfileHook.createRegTimeView$lambda$19$lambda$18(activity, regTimeText, view);
            }
        });
        return textView;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createRegTimeView$lambda$19$lambda$18(Activity activity, String regTimeText, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(regTimeText, "$regTimeText");
        try {
            Object systemService = activity.getSystemService("clipboard");
            ClipboardManager clipboardManager = systemService instanceof ClipboardManager ? (ClipboardManager) systemService : null;
            if (clipboardManager != null) {
                clipboardManager.setPrimaryClip(ClipData.newPlainText("注册时间", regTimeText));
            }
            Toast.makeText(activity, "已复制: " + regTimeText, 0).show();
        } catch (Exception unused) {
        }
    }

    private final Pair<ViewGroup, ViewGroup> findProfileCardContainer(ViewGroup rootView, Context context) {
        View findViewById;
        try {
            int identifier = context.getResources().getIdentifier("v_userinfo_card_bg", "id", context.getPackageName());
            if (identifier == 0 || (findViewById = rootView.findViewById(identifier)) == null) {
                return null;
            }
            ViewParent parent = findViewById.getParent();
            ViewGroup viewGroup = parent instanceof ViewGroup ? (ViewGroup) parent : null;
            if (viewGroup == null) {
                return null;
            }
            ViewParent parent2 = viewGroup.getParent();
            ViewGroup viewGroup2 = parent2 instanceof ViewGroup ? (ViewGroup) parent2 : null;
            if (viewGroup2 == null) {
                return null;
            }
            int identifier2 = context.getResources().getIdentifier("cl_user_info_card_root", "id", context.getPackageName());
            return new Pair<>(viewGroup2, identifier2 != 0 ? (ViewGroup) rootView.findViewById(identifier2) : null);
        } catch (Exception unused) {
            return null;
        }
    }

    private final View findOuterCardAnchor(ViewGroup rootView, Context context) {
        View findViewById;
        Iterator it = CollectionsKt.listOf((Object[]) new String[]{"ell_expand", "scl_userinfo_card", "cl_user_info_card_root"}).iterator();
        while (it.hasNext()) {
            int identifier = context.getResources().getIdentifier((String) it.next(), "id", context.getPackageName());
            if (identifier != 0 && (findViewById = rootView.findViewById(identifier)) != null && findViewById.getVisibility() == 0) {
                return findViewById;
            }
        }
        return null;
    }

    private final int computeStartInParent(ViewGroup parent, View anchor, int fallback) {
        if (anchor == null) {
            return fallback;
        }
        try {
            int[] iArr = new int[2];
            int[] iArr2 = new int[2];
            parent.getLocationOnScreen(iArr);
            anchor.getLocationOnScreen(iArr2);
            int i = iArr2[0] - iArr[0];
            return i >= 0 ? i : fallback;
        } catch (Throwable unused) {
            return fallback;
        }
    }

    private final int dp(Context context, int value) {
        return (int) (value * context.getResources().getDisplayMetrics().density);
    }
}
