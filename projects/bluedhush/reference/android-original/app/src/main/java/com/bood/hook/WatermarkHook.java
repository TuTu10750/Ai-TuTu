package com.bood.hook;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.File;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: WatermarkHook.kt */
@Metadata(d1 = {"\u0000\u001a\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0007\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\b"}, d2 = {"Lcom/bood/hook/WatermarkHook;", "Lcom/bood/hook/BaseHook;", "()V", "hookPhotoSave", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class WatermarkHook implements BaseHook {
    public static final WatermarkHook INSTANCE = new WatermarkHook();

    private WatermarkHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookPhotoSave(lpparam);
    }

    private final void hookPhotoSave(final XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedHelpers.findAndHookMethod("com.soft.blued.ui.photo.fragment.BasePhotoFragment", lpparam.classLoader, "a", new Object[]{File.class, String.class, new XC_MethodHook() { // from class: com.bood.hook.WatermarkHook$hookPhotoSave$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Bitmap decodeFile;
                    Intrinsics.checkNotNullParameter(param, "param");
                    boolean z = false;
                    Object obj = param.args[0];
                    Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type java.io.File");
                    File file = (File) obj;
                    try {
                        Object callStaticMethod = XposedHelpers.callStaticMethod(lpparam.classLoader.loadClass(Config.TargetClasses.CHAT_HELPER_V4), "a", new Object[]{file});
                        Boolean bool = callStaticMethod instanceof Boolean ? (Boolean) callStaticMethod : null;
                        if (bool != null) {
                            z = bool.booleanValue();
                        }
                    } catch (Throwable unused) {
                    }
                    if (z || (decodeFile = BitmapFactory.decodeFile(file.getAbsolutePath())) == null) {
                        return;
                    }
                    try {
                        XposedHelpers.callStaticMethod(lpparam.classLoader.loadClass("com.blued.android.framework.utils.ImageUtils"), "a", new Object[]{decodeFile});
                        param.setResult((Object) null);
                    } catch (Throwable unused2) {
                    }
                }
            }});
        } catch (Throwable unused) {
        }
    }
}
