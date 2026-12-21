package com.bood.hook;

import android.util.Log;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: EventTrackHook.kt */
@Metadata(d1 = {"\u0000,\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0002J\u0010\u0010\r\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\u0006\u001a\b\u0018\u00010\u0007R\u00020\bX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u000e"}, d2 = {"Lcom/bood/hook/EventTrackHook;", "Lcom/bood/hook/BaseHook;", "()V", "PREF_KEY", "", "TAG", "hook", "Lde/robv/android/xposed/XC_MethodHook$Unhook;", "Lde/robv/android/xposed/XC_MethodHook;", "blockStatisticBizClient", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class EventTrackHook implements BaseHook {
    public static final EventTrackHook INSTANCE = new EventTrackHook();
    private static final String PREF_KEY = "switch_block_event_track";
    private static final String TAG = "EventTrackHook";
    private static XC_MethodHook.Unhook hook;

    private EventTrackHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            blockStatisticBizClient(lpparam);
        } catch (Throwable th) {
            Log.e(TAG, "Failed to hook EventTrack", th);
        }
    }

    private final void blockStatisticBizClient(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.statistics.biz.Client");
            final Class<?> loadClass2 = lpparam.classLoader.loadClass("com.google.protobuf.Message");
            Intrinsics.checkNotNull(loadClass);
            hook = XposedBridge.hookMethod(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.EventTrackHook$blockStatisticBizClient$method$1
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], loadClass2) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], Long.TYPE)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new XC_MethodHook() { // from class: com.bood.hook.EventTrackHook$blockStatisticBizClient$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_block_event_track", null, 2, null)) {
                        Log.d("EventTrackHook", "Block event track, original message: " + param.args[0]);
                        param.args[0] = null;
                        param.setResult((Object) null);
                    }
                }
            });
        } catch (Throwable th) {
            Log.e(TAG, "Failed to block StatisticBizClient", th);
        }
    }
}
