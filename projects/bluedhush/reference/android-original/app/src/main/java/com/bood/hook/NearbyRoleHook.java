package com.bood.hook;

import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.LinearLayout;
import android.widget.TextView;
import androidx.constraintlayout.core.motion.utils.TypedValues;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: NearbyRoleHook.kt */
@Metadata(d1 = {"\u00008\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0000\n\u0002\b\u0005\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\bH\u0002J\u0010\u0010\f\u001a\u00020\r2\u0006\u0010\u000e\u001a\u00020\u000fH\u0016J\u0018\u0010\u0010\u001a\u00020\r2\u0006\u0010\u0011\u001a\u00020\u00122\u0006\u0010\u0013\u001a\u00020\u0004H\u0002J\u0018\u0010\u0014\u001a\u00020\r2\u0006\u0010\u0011\u001a\u00020\u00122\u0006\u0010\u0013\u001a\u00020\u0004H\u0002J\u0018\u0010\u0015\u001a\u00020\u00042\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u0016\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u0017"}, d2 = {"Lcom/bood/hook/NearbyRoleHook;", "Lcom/bood/hook/BaseHook;", "()V", "ROLE_TAG_KEY", "", "SEP_TAG_KEY", "TAG", "dpToPx", "", "context", "Landroid/content/Context;", "dp", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "injectRoleToGridItem", "holder", "", "role", "injectRoleToListItem", "resolveRoleName", "roleRaw", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class NearbyRoleHook implements BaseHook {
    public static final NearbyRoleHook INSTANCE = new NearbyRoleHook();
    private static final String ROLE_TAG_KEY = "llhook_nearby_role_tag";
    private static final String SEP_TAG_KEY = "llhook_nearby_role_sep_tag";
    private static final String TAG = "llhook-NearbyRole";

    private NearbyRoleHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.chad.library.adapter.base.BaseQuickAdapter");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.NearbyRoleHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onBindViewHolder") && findMethod.getParameterTypes().length == 2);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.NearbyRoleHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* JADX WARN: Code restructure failed: missing block: B:17:0x004b, code lost:
                
                    return;
                 */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r8) {
                    /*
                        r7 = this;
                        java.lang.String r0 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r8, r0)
                        java.lang.Object r0 = r8.thisObject     // Catch: java.lang.Throwable -> L9e
                        java.lang.Object[] r1 = r8.args     // Catch: java.lang.Throwable -> L9e
                        r2 = 0
                        r1 = r1[r2]     // Catch: java.lang.Throwable -> L9e
                        java.lang.Object[] r8 = r8.args     // Catch: java.lang.Throwable -> L9e
                        r3 = 1
                        r8 = r8[r3]     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r4 = "null cannot be cast to non-null type kotlin.Int"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r8, r4)     // Catch: java.lang.Throwable -> L9e
                        java.lang.Integer r8 = (java.lang.Integer) r8     // Catch: java.lang.Throwable -> L9e
                        int r8 = r8.intValue()     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r4 = "getItem"
                        java.lang.Object[] r5 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L9e
                        java.lang.Integer r8 = java.lang.Integer.valueOf(r8)     // Catch: java.lang.Throwable -> L9e
                        r5[r2] = r8     // Catch: java.lang.Throwable -> L9e
                        java.lang.Object r8 = de.robv.android.xposed.XposedHelpers.callMethod(r0, r4, r5)     // Catch: java.lang.Throwable -> L9e
                        if (r8 != 0) goto L2d
                        return
                    L2d:
                        java.lang.String r4 = "role"
                        java.lang.Object r8 = de.robv.android.xposed.XposedHelpers.getObjectField(r8, r4)     // Catch: java.lang.Throwable -> L9e
                        boolean r4 = r8 instanceof java.lang.String     // Catch: java.lang.Throwable -> L9e
                        r5 = 0
                        if (r4 == 0) goto L3b
                        java.lang.String r8 = (java.lang.String) r8     // Catch: java.lang.Throwable -> L9e
                        goto L3c
                    L3b:
                        r8 = r5
                    L3c:
                        r4 = r8
                        java.lang.CharSequence r4 = (java.lang.CharSequence) r4     // Catch: java.lang.Throwable -> L9e
                        if (r4 == 0) goto L49
                        int r4 = r4.length()     // Catch: java.lang.Throwable -> L9e
                        if (r4 != 0) goto L48
                        goto L49
                    L48:
                        r3 = r2
                    L49:
                        if (r3 == 0) goto L4c
                        return
                    L4c:
                        java.lang.String r3 = "itemView"
                        java.lang.Object r3 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r3)     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r4 = "null cannot be cast to non-null type android.view.View"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r3, r4)     // Catch: java.lang.Throwable -> L9e
                        android.view.View r3 = (android.view.View) r3     // Catch: java.lang.Throwable -> L9e
                        com.bood.hook.NearbyRoleHook r4 = com.bood.hook.NearbyRoleHook.INSTANCE     // Catch: java.lang.Throwable -> L9e
                        android.content.Context r3 = r3.getContext()     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r6 = "getContext(...)"
                        kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r3, r6)     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r8 = com.bood.hook.NearbyRoleHook.access$resolveRoleName(r4, r3, r8)     // Catch: java.lang.Throwable -> L9e
                        java.lang.Class r0 = r0.getClass()     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r0 = r0.getName()     // Catch: java.lang.Throwable -> L9e
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r0)     // Catch: java.lang.Throwable -> L9e
                        r3 = r0
                        java.lang.CharSequence r3 = (java.lang.CharSequence) r3     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r4 = "PeopleList"
                        java.lang.CharSequence r4 = (java.lang.CharSequence) r4     // Catch: java.lang.Throwable -> L9e
                        r6 = 2
                        boolean r3 = kotlin.text.StringsKt.contains$default(r3, r4, r2, r6, r5)     // Catch: java.lang.Throwable -> L9e
                        if (r3 == 0) goto L8a
                        com.bood.hook.NearbyRoleHook r0 = com.bood.hook.NearbyRoleHook.INSTANCE     // Catch: java.lang.Throwable -> L9e
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r1)     // Catch: java.lang.Throwable -> L9e
                        com.bood.hook.NearbyRoleHook.access$injectRoleToListItem(r0, r1, r8)     // Catch: java.lang.Throwable -> L9e
                        goto L9e
                    L8a:
                        java.lang.CharSequence r0 = (java.lang.CharSequence) r0     // Catch: java.lang.Throwable -> L9e
                        java.lang.String r3 = "PeopleGrid"
                        java.lang.CharSequence r3 = (java.lang.CharSequence) r3     // Catch: java.lang.Throwable -> L9e
                        boolean r0 = kotlin.text.StringsKt.contains$default(r0, r3, r2, r6, r5)     // Catch: java.lang.Throwable -> L9e
                        if (r0 == 0) goto L9e
                        com.bood.hook.NearbyRoleHook r0 = com.bood.hook.NearbyRoleHook.INSTANCE     // Catch: java.lang.Throwable -> L9e
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r1)     // Catch: java.lang.Throwable -> L9e
                        com.bood.hook.NearbyRoleHook.access$injectRoleToGridItem(r0, r1, r8)     // Catch: java.lang.Throwable -> L9e
                    L9e:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.NearbyRoleHook$init$2.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("llhook-NearbyRole Hook BaseQuickAdapter.onBindViewHolder 成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-NearbyRole Hook 失败: " + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void injectRoleToListItem(Object holder, String role) {
        int color;
        int color2;
        Object objectField = XposedHelpers.getObjectField(holder, "itemView");
        Intrinsics.checkNotNull(objectField, "null cannot be cast to non-null type android.view.View");
        View view = (View) objectField;
        Context context = view.getContext();
        int identifier = context.getResources().getIdentifier("ll_basic_info_weight", "id", context.getPackageName());
        View findViewById = identifier != 0 ? view.findViewById(identifier) : null;
        if (findViewById == null) {
            return;
        }
        ViewParent parent = findViewById.getParent();
        ViewGroup viewGroup = parent instanceof ViewGroup ? (ViewGroup) parent : null;
        if (viewGroup == null) {
            return;
        }
        int identifier2 = context.getResources().getIdentifier("ct_basic_info_weight", "id", context.getPackageName());
        View findViewById2 = identifier2 != 0 ? view.findViewById(identifier2) : null;
        int identifier3 = context.getResources().getIdentifier("tv_basic_info_weight", "id", context.getPackageName());
        TextView textView = identifier3 != 0 ? (TextView) view.findViewById(identifier3) : null;
        Drawable background = findViewById2 != null ? findViewById2.getBackground() : null;
        ColorDrawable colorDrawable = background instanceof ColorDrawable ? (ColorDrawable) background : null;
        if (colorDrawable != null) {
            color = colorDrawable.getColor();
        } else {
            int identifier4 = context.getResources().getIdentifier("ColorMid11_10", TypedValues.Custom.S_COLOR, context.getPackageName());
            color = identifier4 != 0 ? context.getResources().getColor(identifier4, context.getTheme()) : Color.parseColor("#0d000000");
        }
        if (textView != null) {
            color2 = textView.getCurrentTextColor();
        } else {
            int identifier5 = context.getResources().getIdentifier("ColorMid09", TypedValues.Custom.S_COLOR, context.getPackageName());
            color2 = identifier5 != 0 ? context.getResources().getColor(identifier5, context.getTheme()) : Color.parseColor("#777777");
        }
        TextView textView2 = (TextView) viewGroup.findViewWithTag(ROLE_TAG_KEY);
        View findViewWithTag = viewGroup.findViewWithTag(SEP_TAG_KEY);
        int identifier6 = context.getResources().getIdentifier("shape_split_line_path", "drawable", context.getPackageName());
        boolean z = (context.getResources().getConfiguration().uiMode & 48) == 32;
        int identifier7 = context.getResources().getIdentifier("cut_point", TypedValues.Custom.S_STRING, context.getPackageName());
        String string = identifier7 != 0 ? context.getString(identifier7) : "/";
        Intrinsics.checkNotNull(string);
        if ((findViewWithTag == null || (z && !(findViewWithTag instanceof TextView)) || (!z && (findViewWithTag instanceof TextView))) && findViewWithTag != null) {
            viewGroup.removeView(findViewWithTag);
            findViewWithTag = null;
        }
        if (findViewWithTag == null || textView2 == null) {
            if (z) {
                TextView textView3 = new TextView(context);
                textView3.setTag(SEP_TAG_KEY);
                textView3.setTextSize(11.0f);
                textView3.setTextColor(color2);
                textView3.setBackgroundColor(color);
                textView3.setGravity(17);
                NearbyRoleHook nearbyRoleHook = INSTANCE;
                Intrinsics.checkNotNull(context);
                textView3.setPadding(nearbyRoleHook.dpToPx(context, 2), 0, nearbyRoleHook.dpToPx(context, 2), 0);
                textView3.setLayoutParams(new LinearLayout.LayoutParams(-2, nearbyRoleHook.dpToPx(context, 15)));
                textView3.setText(string);
                findViewWithTag = textView3;
            } else {
                View view2 = new View(context);
                view2.setTag(SEP_TAG_KEY);
                if (identifier6 != 0) {
                    view2.setBackgroundResource(identifier6);
                } else {
                    view2.setBackgroundColor(color);
                }
                NearbyRoleHook nearbyRoleHook2 = INSTANCE;
                Intrinsics.checkNotNull(context);
                view2.setLayoutParams(new LinearLayout.LayoutParams(nearbyRoleHook2.dpToPx(context, 6), nearbyRoleHook2.dpToPx(context, 15)));
                findViewWithTag = view2;
            }
            TextView textView4 = new TextView(context);
            textView4.setTag(ROLE_TAG_KEY);
            textView4.setTextSize(11.0f);
            textView4.setTextColor(color2);
            textView4.setBackgroundColor(color);
            textView4.setGravity(17);
            NearbyRoleHook nearbyRoleHook3 = INSTANCE;
            textView4.setPadding(nearbyRoleHook3.dpToPx(context, 2), 0, nearbyRoleHook3.dpToPx(context, 2), 0);
            textView4.setLayoutParams(new LinearLayout.LayoutParams(-2, nearbyRoleHook3.dpToPx(context, 15)));
            int indexOfChild = viewGroup.indexOfChild(findViewById);
            viewGroup.addView(findViewWithTag, indexOfChild + 1);
            viewGroup.addView(textView4, indexOfChild + 2);
            textView2 = textView4;
        } else {
            if (z && (findViewWithTag instanceof TextView)) {
                TextView textView5 = (TextView) findViewWithTag;
                textView5.setTextColor(color2);
                findViewWithTag.setBackgroundColor(color);
                textView5.setText(string);
            } else if (!z) {
                if (identifier6 != 0) {
                    findViewWithTag.setBackgroundResource(identifier6);
                } else {
                    findViewWithTag.setBackgroundColor(color);
                }
            }
            textView2.setTextColor(color2);
            textView2.setBackgroundColor(color);
        }
        textView2.setText(role);
        findViewWithTag.setVisibility(0);
        textView2.setVisibility(0);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void injectRoleToGridItem(Object holder, String role) {
        Object objectField = XposedHelpers.getObjectField(holder, "itemView");
        Intrinsics.checkNotNull(objectField, "null cannot be cast to non-null type android.view.View");
        View view = (View) objectField;
        Context context = view.getContext();
        int identifier = context.getResources().getIdentifier("name_view", "id", context.getPackageName());
        if (identifier == 0) {
            return;
        }
        View findViewById = view.findViewById(identifier);
        TextView textView = findViewById instanceof TextView ? (TextView) findViewById : null;
        if (textView == null) {
            return;
        }
        ViewParent parent = textView.getParent();
        ViewGroup viewGroup = parent instanceof ViewGroup ? (ViewGroup) parent : null;
        if (viewGroup == null) {
            return;
        }
        TextView textView2 = (TextView) viewGroup.findViewWithTag(ROLE_TAG_KEY);
        if (textView2 == null) {
            textView2 = new TextView(context);
            textView2.setTag(ROLE_TAG_KEY);
            textView2.setTextSize(9.0f);
            textView2.setTextColor(-1);
            GradientDrawable gradientDrawable = new GradientDrawable();
            gradientDrawable.setColor(-9633537);
            gradientDrawable.setCornerRadius(6.0f);
            textView2.setBackground(gradientDrawable);
            textView2.setPadding(4, 0, 4, 0);
            textView2.setGravity(17);
            textView2.setMaxLines(1);
            if (viewGroup instanceof LinearLayout) {
                LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-2, -2);
                layoutParams.setMarginStart(4);
                layoutParams.topMargin = 1;
                layoutParams.bottomMargin = 1;
                textView2.setLayoutParams(layoutParams);
            }
            int indexOfChild = viewGroup.indexOfChild(textView);
            if (indexOfChild >= 0) {
                viewGroup.addView(textView2, indexOfChild + 1);
            } else {
                viewGroup.addView(textView2);
            }
        }
        textView2.setText(role);
        textView2.setVisibility(0);
    }

    private final int dpToPx(Context context, int dp) {
        return (int) (dp * context.getResources().getDisplayMetrics().density);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String resolveRoleName(Context context, String roleRaw) {
        try {
            String[] strArr = {"com.blued.android.module.common.user.UserInfoHelper", "com.blued.android.module.common.p223user.UserInfoHelper"};
            for (int i = 0; i < 2; i++) {
                Class findClassIfExists = XposedHelpers.findClassIfExists(strArr[i], context.getClassLoader());
                if (findClassIfExists != null) {
                    Method[] declaredMethods = findClassIfExists.getDeclaredMethods();
                    Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
                    for (Method method : declaredMethods) {
                        if (Intrinsics.areEqual(method.getReturnType(), String.class) && method.getParameterTypes().length == 2 && Intrinsics.areEqual(method.getParameterTypes()[0], Context.class) && Intrinsics.areEqual(method.getParameterTypes()[1], String.class)) {
                            method.setAccessible(true);
                            Object invoke = method.invoke(null, context, roleRaw);
                            String str = invoke instanceof String ? (String) invoke : null;
                            String str2 = str;
                            if (!(str2 == null || str2.length() == 0)) {
                                return str;
                            }
                        }
                    }
                }
            }
        } catch (Throwable unused) {
        }
        return roleRaw;
    }
}
