package com.bood.hook;

import android.content.Context;
import android.graphics.Color;
import android.text.SpannableString;
import android.text.style.ForegroundColorSpan;
import android.text.style.RelativeSizeSpan;
import android.text.style.StyleSpan;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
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
import kotlin.text.StringsKt;

/* compiled from: DeletedUserMarkHook.kt */
@Metadata(d1 = {"\u0000:\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0000\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\"\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\u00042\b\u0010\f\u001a\u0004\u0018\u00010\u0004H\u0002J\"\u0010\r\u001a\u00020\b2\u0006\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u000b\u001a\u00020\u00042\b\u0010\f\u001a\u0004\u0018\u00010\u0004H\u0002J\u0012\u0010\u0010\u001a\u0004\u0018\u00010\u00042\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0012\u0010\u0013\u001a\u0004\u0018\u00010\u00042\u0006\u0010\u0014\u001a\u00020\u0012H\u0002J\u0012\u0010\u0015\u001a\u0004\u0018\u00010\u000f2\u0006\u0010\u0016\u001a\u00020\nH\u0002J\u0010\u0010\u0017\u001a\u00020\b2\u0006\u0010\u0018\u001a\u00020\u0019H\u0016J\u0010\u0010\u001a\u001a\u00020\u00042\u0006\u0010\u001b\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u001c"}, d2 = {"Lcom/bood/hook/DeletedUserMarkHook;", "Lcom/bood/hook/BaseHook;", "()V", "MARK_COLOR", "", "MARK_TEXT", "TAG", "applyDeletedMark", "", "itemView", "Landroid/view/View;", "uid", "authoritativeName", "applyMarkToTextView", "nameView", "Landroid/widget/TextView;", "extractName", "item", "", "extractNameFromEntity", "entity", "findTextViewWithName", "view", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "stripMark", "text", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class DeletedUserMarkHook implements BaseHook {
    public static final DeletedUserMarkHook INSTANCE = new DeletedUserMarkHook();
    private static final String MARK_COLOR = "#FF3B30";
    private static final String MARK_TEXT = "[消失过]";
    private static final String TAG = "llhook-DeletedUserMark";

    private DeletedUserMarkHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.chad.library.adapter.base.BaseQuickAdapter");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.DeletedUserMarkHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onBindViewHolder") && findMethod.getParameterTypes().length == 2);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.DeletedUserMarkHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* JADX WARN: Removed duplicated region for block: B:18:0x0073 A[ADDED_TO_REGION] */
                /* JADX WARN: Removed duplicated region for block: B:26:0x0091 A[Catch: all -> 0x00d2, TryCatch #0 {all -> 0x00d2, blocks: (B:3:0x0005, B:5:0x0036, B:9:0x0047, B:11:0x0054, B:13:0x0061, B:21:0x0076, B:24:0x0087, B:26:0x0091, B:28:0x0097, B:30:0x00a2, B:32:0x00a8, B:34:0x00b3, B:39:0x00ba), top: B:2:0x0005 }] */
                /* JADX WARN: Removed duplicated region for block: B:28:0x0097 A[Catch: all -> 0x00d2, TryCatch #0 {all -> 0x00d2, blocks: (B:3:0x0005, B:5:0x0036, B:9:0x0047, B:11:0x0054, B:13:0x0061, B:21:0x0076, B:24:0x0087, B:26:0x0091, B:28:0x0097, B:30:0x00a2, B:32:0x00a8, B:34:0x00b3, B:39:0x00ba), top: B:2:0x0005 }] */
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
                        java.lang.Object r0 = r11.thisObject     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Object[] r1 = r11.args     // Catch: java.lang.Throwable -> Ld2
                        r2 = 0
                        r1 = r1[r2]     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Object[] r11 = r11.args     // Catch: java.lang.Throwable -> Ld2
                        r3 = 1
                        r11 = r11[r3]     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r4 = "null cannot be cast to non-null type kotlin.Int"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r11, r4)     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Integer r11 = (java.lang.Integer) r11     // Catch: java.lang.Throwable -> Ld2
                        int r11 = r11.intValue()     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Class r4 = r0.getClass()     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r4 = r4.getName()     // Catch: java.lang.Throwable -> Ld2
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r4)     // Catch: java.lang.Throwable -> Ld2
                        r5 = r4
                        java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r6 = "PeopleList"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Ld2
                        r7 = 2
                        r8 = 0
                        boolean r5 = kotlin.text.StringsKt.contains$default(r5, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Ld2
                        if (r5 != 0) goto L46
                        r5 = r4
                        java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r6 = "PeopleGrid"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Ld2
                        boolean r5 = kotlin.text.StringsKt.contains$default(r5, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Ld2
                        if (r5 == 0) goto L44
                        goto L46
                    L44:
                        r5 = r2
                        goto L47
                    L46:
                        r5 = r3
                    L47:
                        r6 = r4
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r9 = "Visitor"
                        java.lang.CharSequence r9 = (java.lang.CharSequence) r9     // Catch: java.lang.Throwable -> Ld2
                        boolean r6 = kotlin.text.StringsKt.contains$default(r6, r9, r2, r7, r8)     // Catch: java.lang.Throwable -> Ld2
                        if (r6 != 0) goto L70
                        r6 = r4
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r9 = "Visited"
                        java.lang.CharSequence r9 = (java.lang.CharSequence) r9     // Catch: java.lang.Throwable -> Ld2
                        boolean r6 = kotlin.text.StringsKt.contains$default(r6, r9, r2, r7, r8)     // Catch: java.lang.Throwable -> Ld2
                        if (r6 != 0) goto L70
                        java.lang.CharSequence r4 = (java.lang.CharSequence) r4     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r6 = "Visit"
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> Ld2
                        boolean r4 = kotlin.text.StringsKt.contains$default(r4, r6, r2, r7, r8)     // Catch: java.lang.Throwable -> Ld2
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
                        java.lang.String r4 = "getItem"
                        java.lang.Object[] r3 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Integer r11 = java.lang.Integer.valueOf(r11)     // Catch: java.lang.Throwable -> Ld2
                        r3[r2] = r11     // Catch: java.lang.Throwable -> Ld2
                        java.lang.Object r11 = de.robv.android.xposed.XposedHelpers.callMethod(r0, r4, r3)     // Catch: java.lang.Throwable -> Ld2
                        if (r11 != 0) goto L87
                        return
                    L87:
                        java.lang.String r0 = "uid"
                        java.lang.Object r0 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Ld2
                        boolean r2 = r0 instanceof java.lang.String     // Catch: java.lang.Throwable -> Ld2
                        if (r2 == 0) goto L94
                        java.lang.String r0 = (java.lang.String) r0     // Catch: java.lang.Throwable -> Ld2
                        goto L95
                    L94:
                        r0 = r8
                    L95:
                        if (r0 != 0) goto Lba
                        java.lang.String r0 = "visitor_uid"
                        java.lang.Object r0 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Ld2
                        boolean r2 = r0 instanceof java.lang.String     // Catch: java.lang.Throwable -> Ld2
                        if (r2 == 0) goto La5
                        java.lang.String r0 = (java.lang.String) r0     // Catch: java.lang.Throwable -> Ld2
                        goto La6
                    La5:
                        r0 = r8
                    La6:
                        if (r0 != 0) goto Lba
                        java.lang.String r0 = "visited_uid"
                        java.lang.Object r0 = de.robv.android.xposed.XposedHelpers.getObjectField(r11, r0)     // Catch: java.lang.Throwable -> Ld2
                        boolean r2 = r0 instanceof java.lang.String     // Catch: java.lang.Throwable -> Ld2
                        if (r2 == 0) goto Lb6
                        r8 = r0
                        java.lang.String r8 = (java.lang.String) r8     // Catch: java.lang.Throwable -> Ld2
                    Lb6:
                        if (r8 != 0) goto Lb9
                        return
                    Lb9:
                        r0 = r8
                    Lba:
                        java.lang.String r2 = "itemView"
                        java.lang.Object r1 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r2)     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r2 = "null cannot be cast to non-null type android.view.View"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r1, r2)     // Catch: java.lang.Throwable -> Ld2
                        android.view.View r1 = (android.view.View) r1     // Catch: java.lang.Throwable -> Ld2
                        com.bood.hook.DeletedUserMarkHook r2 = com.bood.hook.DeletedUserMarkHook.INSTANCE     // Catch: java.lang.Throwable -> Ld2
                        java.lang.String r11 = com.bood.hook.DeletedUserMarkHook.access$extractName(r2, r11)     // Catch: java.lang.Throwable -> Ld2
                        com.bood.hook.DeletedUserMarkHook r2 = com.bood.hook.DeletedUserMarkHook.INSTANCE     // Catch: java.lang.Throwable -> Ld2
                        com.bood.hook.DeletedUserMarkHook.access$applyDeletedMark(r2, r1, r0, r11)     // Catch: java.lang.Throwable -> Ld2
                    Ld2:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.DeletedUserMarkHook$init$2.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("llhook-DeletedUserMark: Hook BaseQuickAdapter 成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-DeletedUserMark: Hook BaseQuickAdapter 失败: " + th.getMessage());
        }
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.find.viewholder.VisitorViewHolder", lpparam.classLoader);
            if (findClassIfExists == null) {
                findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.find.viewholder.VisitorViewHolder", lpparam.classLoader);
            }
            if (findClassIfExists == null) {
                XposedBridge.log("llhook-DeletedUserMark: Hook VisitorViewHolder 失败: 类未找到");
            } else {
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(findClassIfExists, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.DeletedUserMarkHook$init$3
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 2);
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.DeletedUserMarkHook$init$4
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        String extractName;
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
                            Object objectField2 = XposedHelpers.getObjectField(obj, "b");
                            TextView textView = objectField2 instanceof TextView ? (TextView) objectField2 : null;
                            if (textView == null) {
                                return;
                            }
                            extractName = DeletedUserMarkHook.INSTANCE.extractName(obj2);
                            DeletedUserMarkHook.INSTANCE.applyMarkToTextView(textView, str, extractName);
                        } catch (Throwable unused) {
                        }
                    }
                });
                XposedBridge.log("llhook-DeletedUserMark: Hook VisitorViewHolder 成功");
            }
        } catch (Throwable th2) {
            XposedBridge.log("llhook-DeletedUserMark: Hook VisitorViewHolder 失败: " + th2.getMessage());
        }
        try {
            XposedBridge.hookAllMethods(lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW), "c", new XC_MethodHook() { // from class: com.bood.hook.DeletedUserMarkHook$init$5
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Object obj;
                    String extractNameFromEntity;
                    int identifier;
                    TextView textView;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        Object[] args = param.args;
                        Intrinsics.checkNotNullExpressionValue(args, "args");
                        if ((args.length == 0) || (obj = param.args[0]) == null) {
                            return;
                        }
                        Object objectField = XposedHelpers.getObjectField(obj, "uid");
                        ViewGroup viewGroup = null;
                        String str = objectField instanceof String ? (String) objectField : null;
                        if (str == null) {
                            return;
                        }
                        Object obj2 = param.thisObject;
                        extractNameFromEntity = DeletedUserMarkHook.INSTANCE.extractNameFromEntity(obj);
                        try {
                            Object objectField2 = XposedHelpers.getObjectField(obj2, "b");
                            if (objectField2 instanceof ViewGroup) {
                                viewGroup = (ViewGroup) objectField2;
                            }
                        } catch (Throwable unused) {
                        }
                        if (viewGroup == null || (identifier = viewGroup.getContext().getResources().getIdentifier("tv_name", "id", viewGroup.getContext().getPackageName())) == 0 || (textView = (TextView) viewGroup.findViewById(identifier)) == null) {
                            return;
                        }
                        DeletedUserMarkHook.INSTANCE.applyMarkToTextView(textView, str, extractNameFromEntity);
                    } catch (Throwable unused2) {
                    }
                }
            });
            XposedBridge.log("llhook-DeletedUserMark: Hook UserInfoFragmentNew.c 成功");
        } catch (Throwable th3) {
            XposedBridge.log("llhook-DeletedUserMark: Hook UserInfoFragmentNew 失败: " + th3.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void applyDeletedMark(View itemView, String uid, String authoritativeName) {
        Context context = itemView.getContext();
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
        applyMarkToTextView(textView, uid, authoritativeName);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void applyMarkToTextView(TextView nameView, String uid, String authoritativeName) {
        String str;
        CharSequence text = nameView.getText();
        if (text == null || (str = text.toString()) == null) {
            str = "";
        }
        String str2 = authoritativeName;
        if (str2 == null || str2.length() == 0) {
            authoritativeName = stripMark(str);
        }
        if (Ban2Hook.INSTANCE.isDeletedUser(uid)) {
            String str3 = authoritativeName + MARK_TEXT;
            if (Intrinsics.areEqual(str, str3)) {
                return;
            }
            SpannableString spannableString = new SpannableString(str3);
            int length = authoritativeName.length();
            int length2 = str3.length();
            spannableString.setSpan(new ForegroundColorSpan(Color.parseColor(MARK_COLOR)), length, length2, 33);
            spannableString.setSpan(new RelativeSizeSpan(0.85f), length, length2, 33);
            spannableString.setSpan(new StyleSpan(0), length, length2, 33);
            nameView.setText(spannableString);
            return;
        }
        if (!StringsKt.endsWith$default(StringsKt.trimEnd((CharSequence) str).toString(), "[注销过]", false, 2, (Object) null) || Intrinsics.areEqual(str, authoritativeName)) {
            return;
        }
        nameView.setText(authoritativeName);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String extractName(Object item) {
        String str;
        String str2;
        String[] strArr = {"name", "nick_name", "nickName", "nickname", "user_name", "userName"};
        int i = 0;
        while (true) {
            if (i >= 6) {
                return null;
            }
            try {
                Object objectField = XposedHelpers.getObjectField(item, strArr[i]);
                str = objectField instanceof String ? (String) objectField : null;
                str2 = str;
            } catch (Throwable unused) {
            }
            if (!(str2 == null || str2.length() == 0)) {
                return str;
            }
            i++;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String extractNameFromEntity(Object entity) {
        String str;
        String str2;
        String[] strArr = {"name", "nick_name", "nickName", "nickname", "user_name", "userName"};
        int i = 0;
        while (true) {
            if (i >= 6) {
                return null;
            }
            try {
                Object objectField = XposedHelpers.getObjectField(entity, strArr[i]);
                str = objectField instanceof String ? (String) objectField : null;
                str2 = str;
            } catch (Throwable unused) {
            }
            if (!(str2 == null || str2.length() == 0)) {
                return str;
            }
            i++;
        }
    }

    private final String stripMark(String text) {
        String obj = StringsKt.trimEnd((CharSequence) text).toString();
        return StringsKt.endsWith$default(obj, "[注销过]", false, 2, (Object) null) ? StringsKt.trimEnd((CharSequence) StringsKt.removeSuffix(obj, (CharSequence) "[注销过]")).toString() : text;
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
}
