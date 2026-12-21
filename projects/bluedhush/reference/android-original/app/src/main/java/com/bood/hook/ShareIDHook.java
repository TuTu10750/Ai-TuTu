package com.bood.hook;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.util.Collection;
import java.util.Iterator;
import kotlin.Metadata;
import kotlin.collections.IntIterator;
import kotlin.jvm.internal.Intrinsics;
import kotlin.ranges.RangesKt;

/* compiled from: ShareIDHook.kt */
@Metadata(d1 = {"\u00006\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\u0004H\u0002J\u0012\u0010\n\u001a\u0004\u0018\u00010\u000b2\u0006\u0010\f\u001a\u00020\u000bH\u0002J\u0010\u0010\r\u001a\u00020\u000e2\u0006\u0010\u000f\u001a\u00020\u0010H\u0002J\u0010\u0010\u0011\u001a\u00020\u000e2\u0006\u0010\u000f\u001a\u00020\u0010H\u0002J\u0010\u0010\u0012\u001a\u00020\u000e2\u0006\u0010\u000f\u001a\u00020\u0010H\u0016R\u0010\u0010\u0003\u001a\u0004\u0018\u00010\u0004X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u0013"}, d2 = {"Lcom/bood/hook/ShareIDHook;", "Lcom/bood/hook/BaseHook;", "()V", "currentUid", "", "createIDLayout", "Landroid/widget/LinearLayout;", "context", "Landroid/content/Context;", "uid", "findShareContentLayout", "Landroid/view/ViewGroup;", "rootView", "hookShareDialog", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookUserInfoPage", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ShareIDHook implements BaseHook {
    public static final ShareIDHook INSTANCE = new ShareIDHook();
    private static String currentUid;

    private ShareIDHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookUserInfoPage(lpparam);
        hookShareDialog(lpparam);
    }

    private final void hookUserInfoPage(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedHelpers.findAndHookMethod(lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW), "c", new Object[]{lpparam.classLoader.loadClass("com.blued.android.module.common.user.model.UserInfoEntity"), new XC_MethodHook() { // from class: com.bood.hook.ShareIDHook$hookUserInfoPage$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    super.afterHookedMethod(param);
                    Object obj = param.args[0];
                    ShareIDHook shareIDHook = ShareIDHook.INSTANCE;
                    Object objectField = XposedHelpers.getObjectField(obj, "uid");
                    ShareIDHook.currentUid = objectField instanceof String ? (String) objectField : null;
                }
            }});
        } catch (Throwable unused) {
        }
    }

    private final void hookShareDialog(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(lpparam.classLoader.loadClass("com.soft.blued.ui.common.widget.ShareDialog"), "show", new XC_MethodHook() { // from class: com.bood.hook.ShareIDHook$hookShareDialog$1
                /* JADX WARN: Code restructure failed: missing block: B:12:0x0032, code lost:
                
                    r0 = com.bood.hook.ShareIDHook.INSTANCE.findShareContentLayout(r0);
                 */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void afterHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r4) {
                    /*
                        r3 = this;
                        java.lang.String r0 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r4, r0)
                        super.afterHookedMethod(r4)
                        java.lang.String r0 = com.bood.hook.ShareIDHook.access$getCurrentUid$p()
                        if (r0 != 0) goto Lf
                        return
                    Lf:
                        java.lang.Object r4 = r4.thisObject
                        java.lang.String r0 = "null cannot be cast to non-null type android.app.Dialog"
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r4, r0)
                        android.app.Dialog r4 = (android.app.Dialog) r4
                        android.view.Window r0 = r4.getWindow()
                        if (r0 == 0) goto L2e
                        android.view.View r0 = r0.getDecorView()
                        if (r0 == 0) goto L2e
                        r1 = 16908290(0x1020002, float:2.3877235E-38)
                        android.view.View r0 = r0.findViewById(r1)
                        android.view.ViewGroup r0 = (android.view.ViewGroup) r0
                        goto L2f
                    L2e:
                        r0 = 0
                    L2f:
                        if (r0 != 0) goto L32
                        return
                    L32:
                        com.bood.hook.ShareIDHook r1 = com.bood.hook.ShareIDHook.INSTANCE
                        android.view.ViewGroup r0 = com.bood.hook.ShareIDHook.access$findShareContentLayout(r1, r0)
                        if (r0 != 0) goto L3b
                        return
                    L3b:
                        com.bood.hook.ShareIDHook r1 = com.bood.hook.ShareIDHook.INSTANCE
                        android.content.Context r4 = r4.getContext()
                        java.lang.String r2 = "getContext(...)"
                        kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r4, r2)
                        java.lang.String r2 = com.bood.hook.ShareIDHook.access$getCurrentUid$p()
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r2)
                        android.widget.LinearLayout r4 = com.bood.hook.ShareIDHook.access$createIDLayout(r1, r4, r2)
                        android.view.View r4 = (android.view.View) r4
                        int r1 = r0.getChildCount()
                        int r1 = r1 + (-1)
                        r0.addView(r4, r1)
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ShareIDHook$hookShareDialog$1.afterHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final ViewGroup findShareContentLayout(ViewGroup rootView) {
        int childCount = rootView.getChildCount();
        for (int i = 0; i < childCount; i++) {
            View childAt = rootView.getChildAt(i);
            if (childAt instanceof ViewGroup) {
                if (childAt instanceof LinearLayout) {
                    LinearLayout linearLayout = (LinearLayout) childAt;
                    boolean z = true;
                    if (linearLayout.getOrientation() == 1) {
                        Iterable until = RangesKt.until(0, linearLayout.getChildCount());
                        if (!(until instanceof Collection) || !((Collection) until).isEmpty()) {
                            Iterator it = until.iterator();
                            while (it.hasNext()) {
                                View childAt2 = ((ViewGroup) childAt).getChildAt(((IntIterator) it).nextInt());
                                if ((childAt2 instanceof TextView) && Intrinsics.areEqual(((TextView) childAt2).getText(), "取消")) {
                                    break;
                                }
                            }
                        }
                        z = false;
                        if (z) {
                            return (ViewGroup) childAt;
                        }
                    }
                }
                ViewGroup findShareContentLayout = findShareContentLayout((ViewGroup) childAt);
                if (findShareContentLayout != null) {
                    return findShareContentLayout;
                }
            }
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final LinearLayout createIDLayout(final Context context, final String uid) {
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.setOrientation(0);
        linearLayout.setGravity(17);
        linearLayout.setPadding(0, 30, 0, 30);
        TextView textView = new TextView(context);
        textView.setText("ID:" + uid);
        textView.setTextSize(14.0f);
        textView.setTextColor(-7829368);
        textView.setLayoutParams(new LinearLayout.LayoutParams(-2, -2));
        TextView textView2 = new TextView(context);
        textView2.setText(" 📋");
        textView2.setTextSize(14.0f);
        textView2.setTextColor(-7829368);
        textView2.setLayoutParams(new LinearLayout.LayoutParams(-2, -2));
        textView2.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ShareIDHook$$ExternalSyntheticLambda0
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ShareIDHook.createIDLayout$lambda$4$lambda$3(context, uid, view);
            }
        });
        linearLayout.addView(textView);
        linearLayout.addView(textView2);
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createIDLayout$lambda$4$lambda$3(Context context, String uid, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(uid, "$uid");
        Object systemService = context.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("用户ID", uid));
        Toast.makeText(context, "ID已复制到剪贴板", 0).show();
    }
}
