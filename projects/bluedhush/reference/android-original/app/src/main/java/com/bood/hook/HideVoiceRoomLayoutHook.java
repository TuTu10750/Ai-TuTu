package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.Iterator;
import java.util.List;
import java.util.Set;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.SetsKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.TypeIntrinsics;

/* compiled from: HideVoiceRoomLayoutHook.kt */
@Metadata(d1 = {"\u00008\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\"\n\u0002\u0010\n\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0000\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0002J\u0010\u0010\r\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0016J\u0012\u0010\u000e\u001a\u00020\u000f2\b\u0010\u0010\u001a\u0004\u0018\u00010\u0011H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\u0006\u001a\b\u0012\u0004\u0012\u00020\b0\u0007X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0012"}, d2 = {"Lcom/bood/hook/HideVoiceRoomLayoutHook;", "Lcom/bood/hook/BaseHook;", "()V", "SWITCH_KEY", "", "TAG", "VOICE_ROOM_SESSION_TYPES", "", "", "hookMsgAdapterDataSetter", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "isVoiceRoomSession", "", "obj", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class HideVoiceRoomLayoutHook implements BaseHook {
    private static final String SWITCH_KEY = "switch_hide_voice_room";
    private static final String TAG = "llhook-HideVoiceRoom";
    public static final HideVoiceRoomLayoutHook INSTANCE = new HideVoiceRoomLayoutHook();
    private static final Set<Short> VOICE_ROOM_SESSION_TYPES = SetsKt.setOf((Object[]) new Short[]{(short) 7, (short) 8, (short) 11, (short) 6668});

    private HideVoiceRoomLayoutHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookMsgAdapterDataSetter(lpparam);
    }

    private final void hookMsgAdapterDataSetter(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.msg.adapter.MsgAdapter", lpparam.classLoader);
            if (findClassIfExists == null) {
                HideVoiceRoomLayoutHook hideVoiceRoomLayoutHook = this;
                XposedBridge.log("llhook-HideVoiceRoom: 未找到 MsgAdapter");
                return;
            }
            XposedBridge.log("llhook-HideVoiceRoom: 找到 MsgAdapter");
            String[] strArr = new String[1];
            final String str = "a";
            try {
                HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(findClassIfExists, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.HideVoiceRoomLayoutHook$hookMsgAdapterDataSetter$1
                    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                    {
                        super(1);
                    }

                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        boolean z = false;
                        if (Intrinsics.areEqual(findMethod.getName(), str) && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], List.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], Boolean.TYPE)) {
                            z = true;
                        }
                        return Boolean.valueOf(z);
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.HideVoiceRoomLayoutHook$hookMsgAdapterDataSetter$2
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        boolean isVoiceRoomSession;
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_hide_voice_room", null, 2, null)) {
                            int i = 0;
                            Object obj = param.args[0];
                            List list = TypeIntrinsics.isMutableList(obj) ? (List) obj : null;
                            List list2 = list;
                            if (list2 == null || list2.isEmpty()) {
                                return;
                            }
                            Iterator it = list.iterator();
                            while (it.hasNext()) {
                                isVoiceRoomSession = HideVoiceRoomLayoutHook.INSTANCE.isVoiceRoomSession(it.next());
                                if (isVoiceRoomSession) {
                                    it.remove();
                                    i++;
                                }
                            }
                            if (i > 0) {
                                XposedBridge.log("llhook-HideVoiceRoom: 原地移除语音聊天室 " + i + " 项，剩余 " + list.size() + " 项");
                            }
                        }
                    }
                });
                XposedBridge.log("llhook-HideVoiceRoom: Hook 数据设置方法成功: a");
            } catch (Throwable th) {
                XposedBridge.log("llhook-HideVoiceRoom: 尝试 Hook a 失败: " + th.getMessage());
            }
            XposedBridge.log("llhook-HideVoiceRoom: MsgAdapter Hook 完成");
        } catch (Throwable th2) {
            XposedBridge.log("llhook-HideVoiceRoom: hookMsgAdapterDataSetter 失败: " + th2.getMessage());
            th2.printStackTrace();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Can't wrap try/catch for region: R(7:(2:11|12)|(11:(15:14|15|16|(10:18|20|21|22|(1:59)(1:26)|(3:28|(1:57)(1:32)|(2:(1:56)(1:37)|(2:(1:55)(1:42)|(1:44)(4:45|(1:49)|53|54))))|58|(1:49)|53|54)|63|20|21|22|(1:24)|59|(0)|58|(0)|53|54)|20|21|22|(0)|59|(0)|58|(0)|53|54)|66|15|16|(0)|63) */
    /* JADX WARN: Code restructure failed: missing block: B:51:0x00a9, code lost:
    
        de.robv.android.xposed.XposedBridge.log("llhook-HideVoiceRoom: 识别到语音聊天室 (sessionType=" + ((int) r0) + ", nickName=" + r5 + ", lastMsgContent=" + r13 + ")");
     */
    /* JADX WARN: Removed duplicated region for block: B:18:0x003e A[Catch: all -> 0x0041, TRY_LEAVE, TryCatch #1 {all -> 0x0041, blocks: (B:16:0x0034, B:18:0x003e), top: B:15:0x0034 }] */
    /* JADX WARN: Removed duplicated region for block: B:24:0x0052 A[Catch: all -> 0x00d5, TRY_ENTER, TRY_LEAVE, TryCatch #3 {all -> 0x00d5, blocks: (B:21:0x0042, B:24:0x0052, B:30:0x0068, B:35:0x007b, B:40:0x008d, B:51:0x00a9), top: B:20:0x0042 }] */
    /* JADX WARN: Removed duplicated region for block: B:28:0x0063  */
    /* JADX WARN: Removed duplicated region for block: B:47:0x00a3 A[ADDED_TO_REGION] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final boolean isVoiceRoomSession(java.lang.Object r13) {
        /*
            Method dump skipped, instructions count: 237
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.HideVoiceRoomLayoutHook.isVoiceRoomSession(java.lang.Object):boolean");
    }
}
