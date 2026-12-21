package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.Dialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.res.AssetManager;
import android.content.res.ColorStateList;
import android.content.res.Resources;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.PorterDuff;
import android.graphics.PorterDuffXfermode;
import android.graphics.RectF;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.Process;
import android.util.DisplayMetrics;
import android.util.TypedValue;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.Button;
import android.widget.CompoundButton;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.InputStream;
import java.lang.reflect.Method;
import java.net.URL;
import java.security.CodeSource;
import java.security.ProtectionDomain;
import java.util.LinkedHashMap;
import java.util.Map;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.Unit;
import kotlin.io.CloseableKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.functions.Function2;
import kotlin.jvm.functions.Function3;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;
import kotlin.ranges.RangesKt;
import kotlin.text.MatchResult;
import kotlin.text.Regex;
import kotlin.text.StringsKt;
import org.json.JSONObject;

/* compiled from: FloatingUI.kt */
@Metadata(d1 = {"\u0000\u0080\u0001\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010%\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0007\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u0007\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\r\n\u0002\u0010\u0006\n\u0002\b\t\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0017\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0003J\u001a\u0010\u001b\u001a\u0004\u0018\u00010\u00132\u0006\u0010\u0019\u001a\u00020\u001a2\u0006\u0010\u001c\u001a\u00020\u0004H\u0002J\u0015\u0010\u001d\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0000¢\u0006\u0002\b\u001eJ\u0010\u0010\u001f\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J \u0010 \u001a\u00020\u00162\u0006\u0010!\u001a\u00020\"2\u0006\u0010#\u001a\u00020\u00042\u0006\u0010$\u001a\u00020\u0004H\u0002J<\u0010%\u001a\u00020&2\u0006\u0010!\u001a\u00020\"2\u0006\u0010#\u001a\u00020\u00042\u0006\u0010$\u001a\u00020\u00042\f\u0010'\u001a\b\u0012\u0004\u0012\u00020\u00180(2\f\u0010)\u001a\b\u0012\u0004\u0012\u00020\u00180(H\u0002J\u0018\u0010*\u001a\u00020+2\u0006\u0010!\u001a\u00020\"2\u0006\u0010,\u001a\u00020-H\u0002J\u0012\u0010.\u001a\u0004\u0018\u00010\u00132\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J\u0010\u0010/\u001a\u00020\u00182\u0006\u00100\u001a\u000201H\u0016J\u0010\u00102\u001a\u00020\u000f2\u0006\u0010!\u001a\u00020\"H\u0002J\u0010\u00103\u001a\u00020\u000f2\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J\"\u00104\u001a\u0004\u0018\u00010\u00072\u0006\u0010\u0019\u001a\u00020\u001a2\u0006\u00105\u001a\u00020+2\u0006\u00106\u001a\u00020-H\u0002J\u0010\u00107\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J \u00108\u001a\u00020\u00182\u0006\u0010!\u001a\u00020\"2\u0006\u0010$\u001a\u00020\u00042\u0006\u00109\u001a\u00020\u000fH\u0002J\u0015\u0010:\u001a\u00020\u000f2\u0006\u0010\u0019\u001a\u00020\u001aH\u0000¢\u0006\u0002\b;J\u0010\u0010<\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J\"\u0010=\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001a2\b\b\u0002\u0010>\u001a\u00020?2\b\b\u0002\u0010@\u001a\u00020?J\u0010\u0010A\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J\u0010\u0010B\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0002J\u0018\u0010C\u001a\u00020\u00182\u0006\u0010D\u001a\u00020\u00162\u0006\u0010E\u001a\u00020\u000fH\u0002J\u0016\u0010F\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001a2\u0006\u0010G\u001a\u00020\u000fR\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0010\u0010\u0006\u001a\u0004\u0018\u00010\u0007X\u0082\u000e¢\u0006\u0002\n\u0000R\u001c\u0010\b\u001a\u0004\u0018\u00010\tX\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\n\u0010\u000b\"\u0004\b\f\u0010\rR\u000e\u0010\u000e\u001a\u00020\u000fX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0010\u001a\u00020\u0011X\u0082\u0004¢\u0006\u0002\n\u0000R\u0010\u0010\u0012\u001a\u0004\u0018\u00010\u0013X\u0082\u000e¢\u0006\u0002\n\u0000R\u001a\u0010\u0014\u001a\u000e\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u00160\u0015X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006H"}, d2 = {"Lcom/bood/hook/FloatingUI;", "Lcom/bood/hook/BaseHook;", "()V", "KEY_GROUP_PROMPTED", "", "TG_GROUP_URL", "cachedFloatingIcon", "Landroid/graphics/drawable/Drawable;", "hostClassLoader", "Ljava/lang/ClassLoader;", "getHostClassLoader", "()Ljava/lang/ClassLoader;", "setHostClassLoader", "(Ljava/lang/ClassLoader;)V", "isReceiverRegistered", "", "mainHandler", "Landroid/os/Handler;", "moduleResourcesCache", "Landroid/content/res/Resources;", "switchMap", "", "Landroid/widget/Switch;", "addFloatingButton", "", "activity", "Landroid/app/Activity;", "buildResourcesFromApk", "apkPath", "checkAndShowGroupPrompt", "checkAndShowGroupPrompt$app_release", "copyGroupUrl", "createSwitch", "context", "Landroid/content/Context;", "title", "prefKey", "createSwitchWithClick", "Landroid/widget/LinearLayout;", "onClick", "Lkotlin/Function0;", "onLongClick", "dp2px", "", "dp", "", "getModuleResources", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "isDarkMode", "isGroupPrompted", "loadFloatingIcon", "sizePx", "cornerRadiusPx", "markGroupPrompted", "onSwitchChanged", "isChecked", "resetGroupPrompted", "resetGroupPrompted$app_release", "restartHostApp", "showAMapDialog", "radarLat", "", "radarLng", "showJoinGroupPrompt", "showMenuDialog", "tintSwitch", "sw", "dark", "toggleFloatingButton", "show", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class FloatingUI implements BaseHook {
    private static final String KEY_GROUP_PROMPTED = "floating_group_prompted";
    private static final String TG_GROUP_URL = "https://t.me/+aoVz9_S_ZMo0ZWRl";
    private static volatile Drawable cachedFloatingIcon;
    private static ClassLoader hostClassLoader;
    private static boolean isReceiverRegistered;
    private static volatile Resources moduleResourcesCache;
    public static final FloatingUI INSTANCE = new FloatingUI();
    private static final Map<String, Switch> switchMap = new LinkedHashMap();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private FloatingUI() {
    }

    public final ClassLoader getHostClassLoader() {
        return hostClassLoader;
    }

    public final void setHostClassLoader(ClassLoader classLoader) {
        hostClassLoader = classLoader;
    }

    private final Resources getModuleResources(Activity activity) {
        String str;
        String str2;
        String str3;
        Resources buildResourcesFromApk;
        String url;
        CodeSource codeSource;
        URL location;
        Resources buildResourcesFromApk2;
        Resources buildResourcesFromApk3;
        Resources resources = moduleResourcesCache;
        if (resources != null) {
            return resources;
        }
        String modulePath = MainHook.INSTANCE.getModulePath();
        String str4 = modulePath;
        boolean z = true;
        if (!(str4 == null || str4.length() == 0) && (buildResourcesFromApk3 = buildResourcesFromApk(activity, modulePath)) != null) {
            return buildResourcesFromApk3;
        }
        try {
            Resources resources2 = activity.createPackageContext("com.bood.hook", 2).getResources();
            moduleResourcesCache = resources2;
            return resources2;
        } catch (Throwable th) {
            XposedBridge.log("llhook-FloatingUI: createPackageContext 失败: " + th.getMessage());
            try {
                str = activity.getPackageManager().getApplicationInfo("com.bood.hook", 0).sourceDir;
            } catch (Throwable th2) {
                XposedBridge.log("llhook-FloatingUI: PackageManager 查询模块失败: " + th2.getMessage());
                str = null;
            }
            String str5 = str;
            if (!(str5 == null || str5.length() == 0) && (buildResourcesFromApk2 = buildResourcesFromApk(activity, str)) != null) {
                return buildResourcesFromApk2;
            }
            try {
                ProtectionDomain protectionDomain = FloatingUI.class.getProtectionDomain();
                url = (protectionDomain == null || (codeSource = protectionDomain.getCodeSource()) == null || (location = codeSource.getLocation()) == null) ? null : location.toString();
            } catch (Throwable th3) {
                XposedBridge.log("llhook-FloatingUI: 反推 APK 路径失败: " + th3.getMessage());
            }
            if (url != null && StringsKt.startsWith$default(url, "file:", false, 2, (Object) null)) {
                str2 = StringsKt.removePrefix(url, (CharSequence) "file:");
                str3 = str2;
                if (str3 != null && str3.length() != 0) {
                    z = false;
                }
                if (z && (buildResourcesFromApk = buildResourcesFromApk(activity, str2)) != null) {
                    return buildResourcesFromApk;
                }
                XposedBridge.log("llhook-FloatingUI: 无法定位模块 APK 路径");
                return null;
            }
            str2 = null;
            str3 = str2;
            if (str3 != null) {
                z = false;
            }
            if (z) {
            }
            XposedBridge.log("llhook-FloatingUI: 无法定位模块 APK 路径");
            return null;
        }
    }

    private final Resources buildResourcesFromApk(Activity activity, String apkPath) {
        try {
            AssetManager assetManager = (AssetManager) AssetManager.class.newInstance();
            Method declaredMethod = AssetManager.class.getDeclaredMethod("addAssetPath", String.class);
            declaredMethod.setAccessible(true);
            Object invoke = declaredMethod.invoke(assetManager, apkPath);
            Intrinsics.checkNotNull(invoke, "null cannot be cast to non-null type kotlin.Int");
            if (((Integer) invoke).intValue() == 0) {
                XposedBridge.log("llhook-FloatingUI: addAssetPath 返回 0，路径=" + apkPath);
                return null;
            }
            Resources resources = activity.getResources();
            Resources resources2 = new Resources(assetManager, resources.getDisplayMetrics(), resources.getConfiguration());
            moduleResourcesCache = resources2;
            XposedBridge.log("llhook-FloatingUI: 通过 APK 路径加载 Resources 成功: " + apkPath);
            return resources2;
        } catch (Throwable th) {
            XposedBridge.log("llhook-FloatingUI: AssetManager 反射加载失败 (" + apkPath + "): " + th.getMessage());
            return null;
        }
    }

    private final Drawable loadFloatingIcon(Activity activity, int sizePx, float cornerRadiusPx) {
        Drawable drawable = cachedFloatingIcon;
        if (drawable != null) {
            return drawable;
        }
        try {
            Resources moduleResources = getModuleResources(activity);
            if (moduleResources == null) {
                return null;
            }
            int identifier = moduleResources.getIdentifier("ylm", "drawable", "com.bood.hook");
            if (identifier == 0) {
                XposedBridge.log("llhook-FloatingUI: 模块 res 中未找到 drawable/ylm");
                return null;
            }
            BitmapFactory.Options options = new BitmapFactory.Options();
            options.inJustDecodeBounds = true;
            InputStream openRawResource = moduleResources.openRawResource(identifier);
            try {
                BitmapFactory.decodeStream(openRawResource, null, options);
                CloseableKt.closeFinally(openRawResource, null);
                int i = 1;
                while (true) {
                    int i2 = i * 2;
                    if (i2 > Math.max(options.outWidth, options.outHeight) / RangesKt.coerceAtLeast(sizePx, 1)) {
                        break;
                    }
                    i = i2;
                }
                BitmapFactory.Options options2 = new BitmapFactory.Options();
                options2.inSampleSize = i;
                options2.inPreferredConfig = Bitmap.Config.ARGB_8888;
                openRawResource = moduleResources.openRawResource(identifier);
                try {
                    Bitmap decodeStream = BitmapFactory.decodeStream(openRawResource, null, options2);
                    CloseableKt.closeFinally(openRawResource, null);
                    if (decodeStream == null) {
                        return null;
                    }
                    int min = Math.min(decodeStream.getWidth(), decodeStream.getHeight());
                    Bitmap createBitmap = Bitmap.createBitmap(decodeStream, (decodeStream.getWidth() - min) / 2, (decodeStream.getHeight() - min) / 2, min, min);
                    Intrinsics.checkNotNullExpressionValue(createBitmap, "createBitmap(...)");
                    if (createBitmap != decodeStream) {
                        decodeStream.recycle();
                    }
                    Bitmap createScaledBitmap = Bitmap.createScaledBitmap(createBitmap, sizePx, sizePx, true);
                    Intrinsics.checkNotNullExpressionValue(createScaledBitmap, "createScaledBitmap(...)");
                    if (createScaledBitmap != createBitmap) {
                        createBitmap.recycle();
                    }
                    Bitmap createBitmap2 = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888);
                    Intrinsics.checkNotNullExpressionValue(createBitmap2, "createBitmap(...)");
                    Canvas canvas = new Canvas(createBitmap2);
                    Paint paint = new Paint();
                    paint.setAntiAlias(true);
                    paint.setFilterBitmap(true);
                    float f = sizePx;
                    canvas.drawRoundRect(new RectF(0.0f, 0.0f, f, f), cornerRadiusPx, cornerRadiusPx, paint);
                    paint.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.SRC_IN));
                    canvas.drawBitmap(createScaledBitmap, 0.0f, 0.0f, paint);
                    createScaledBitmap.recycle();
                    BitmapDrawable bitmapDrawable = new BitmapDrawable(activity.getResources(), createBitmap2);
                    cachedFloatingIcon = bitmapDrawable;
                    XposedBridge.log("llhook-FloatingUI: ylm.png 图标加载成功 (" + sizePx + "px)");
                    return bitmapDrawable;
                } finally {
                }
            } finally {
                try {
                    throw th;
                } finally {
                }
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-FloatingUI: 加载悬浮窗图标失败: " + th.getMessage());
            return null;
        }
    }

    private final boolean isGroupPrompted(Activity activity) {
        try {
            return activity.getSharedPreferences("llhook_blued_local_v2", 0).getBoolean(KEY_GROUP_PROMPTED, false);
        } catch (Throwable unused) {
            return false;
        }
    }

    private final void markGroupPrompted(Activity activity) {
        try {
            activity.getSharedPreferences("llhook_blued_local_v2", 0).edit().putBoolean(KEY_GROUP_PROMPTED, true).apply();
        } catch (Throwable unused) {
        }
    }

    private final void showJoinGroupPrompt(final Activity activity) {
        try {
            AlertDialog.Builder cancelable = DialogTheme.INSTANCE.builder(activity).setCustomTitle(DialogTheme.INSTANCE.titleView(activity, "加入交流群", "Telegram · 同步最新版本与问题反馈")).setMessage("欢迎使用本模块！\n\n遇到问题、需要帮助、获取最新版本？\n请加入我们的 Telegram 交流群：\n\nhttps://t.me/+aoVz9_S_ZMo0ZWRl").setPositiveButton("立即加群", new DialogInterface.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda1
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    FloatingUI.showJoinGroupPrompt$lambda$10(activity, dialogInterface, i);
                }
            }).setNegativeButton("复制链接", new DialogInterface.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda2
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    FloatingUI.showJoinGroupPrompt$lambda$11(activity, dialogInterface, i);
                }
            }).setNeutralButton("以后再说", (DialogInterface.OnClickListener) null).setCancelable(false);
            DialogTheme dialogTheme = DialogTheme.INSTANCE;
            DialogTheme dialogTheme2 = DialogTheme.INSTANCE;
            Intrinsics.checkNotNull(cancelable);
            dialogTheme.style(dialogTheme2.showStyled(cancelable));
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showJoinGroupPrompt$lambda$10(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            Intent addFlags = new Intent("android.intent.action.VIEW", Uri.parse(TG_GROUP_URL)).addFlags(268435456);
            Intrinsics.checkNotNullExpressionValue(addFlags, "addFlags(...)");
            activity.startActivity(addFlags);
        } catch (Throwable unused) {
            Toast.makeText(activity, "无法打开链接，已复制到剪贴板", 0).show();
            INSTANCE.copyGroupUrl(activity);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showJoinGroupPrompt$lambda$11(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.copyGroupUrl(activity);
    }

    private final void copyGroupUrl(Activity activity) {
        try {
            Object systemService = activity.getSystemService("clipboard");
            Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
            ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("tg_group", TG_GROUP_URL));
            Toast.makeText(activity, "链接已复制：https://t.me/+aoVz9_S_ZMo0ZWRl", 1).show();
        } catch (Throwable unused) {
        }
    }

    public final void checkAndShowGroupPrompt$app_release(Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        if (isGroupPrompted(activity)) {
            return;
        }
        markGroupPrompted(activity);
        showJoinGroupPrompt(activity);
    }

    public final boolean resetGroupPrompted$app_release(Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        try {
            return activity.getSharedPreferences("llhook_blued_local_v2", 0).edit().remove(KEY_GROUP_PROMPTED).commit();
        } catch (Throwable unused) {
            return false;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hostClassLoader = lpparam.classLoader;
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.soft.blued.BluedApplication");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.FloatingUI$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreate"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.FloatingUI$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    boolean z;
                    Intrinsics.checkNotNullParameter(param, "param");
                    z = FloatingUI.isReceiverRegistered;
                    if (z) {
                        return;
                    }
                    FloatingUI floatingUI = FloatingUI.INSTANCE;
                    FloatingUI.isReceiverRegistered = true;
                    Object obj = param.thisObject;
                    Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.content.Context");
                    Context context = (Context) obj;
                    try {
                        FloatingUI$init$2$receiver$1 floatingUI$init$2$receiver$1 = new FloatingUI$init$2$receiver$1();
                        IntentFilter intentFilter = new IntentFilter();
                        intentFilter.addAction("com.bood.hook.PULL_REQUEST");
                        intentFilter.addAction("com.bood.hook.MAIN_SYNC_PUSH");
                        if (Build.VERSION.SDK_INT >= 33) {
                            context.registerReceiver(floatingUI$init$2$receiver$1, intentFilter, 2);
                        } else {
                            context.registerReceiver(floatingUI$init$2$receiver$1, intentFilter);
                        }
                    } catch (Throwable unused) {
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass("com.soft.blued.ui.home.HomeActivity");
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.FloatingUI$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.FloatingUI$init$4
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.thisObject;
                    Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                    Activity activity = (Activity) obj;
                    try {
                        JSONObject pullOfflineData = MapHelper.INSTANCE.pullOfflineData(activity);
                        if (pullOfflineData != null) {
                            long optLong = pullOfflineData.optLong("ts", 0L);
                            SharedPreferences sharedPreferences = activity.getSharedPreferences("llhook_blued_local_v2", 0);
                            if (optLong > sharedPreferences.getLong("master_timestamp", 0L)) {
                                Config.INSTANCE.setCustomLocation(pullOfflineData.optDouble("lat"), pullOfflineData.optDouble("lng"), activity);
                                sharedPreferences.edit().putLong("master_timestamp", optLong).apply();
                            }
                        }
                    } catch (Throwable unused2) {
                    }
                }
            });
        } catch (Throwable unused2) {
        }
        try {
            XposedBridge.hookAllMethods(Activity.class, "onResume", new FloatingUI$init$5());
        } catch (Throwable th) {
            XposedBridge.log("llhook-FloatingUI: hook Activity.onResume 失败: " + th.getMessage());
        }
    }

    public final void toggleFloatingButton(Activity activity, boolean show) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        try {
            ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
            View findViewWithTag = viewGroup != null ? viewGroup.findViewWithTag("llhook_floating_btn") : null;
            if (show && findViewWithTag == null) {
                addFloatingButton(activity);
                return;
            }
            if (show || findViewWithTag == null) {
                return;
            }
            ViewParent parent = findViewWithTag.getParent();
            ViewGroup viewGroup2 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
            if (viewGroup2 != null) {
                viewGroup2.removeView(findViewWithTag);
            }
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void addFloatingButton(final Activity activity) {
        ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
        DisplayMetrics displayMetrics = activity.getResources().getDisplayMetrics();
        final int i = displayMetrics.widthPixels;
        final int i2 = displayMetrics.heightPixels;
        Activity activity2 = activity;
        final int dp2px = dp2px(activity2, 28.0f);
        final int dp2px2 = dp2px(activity2, 30.0f);
        final int dp2px3 = dp2px(activity2, 8.0f);
        final boolean isDarkMode = isDarkMode(activity2);
        final int i3 = DialogTheme.ACCENT;
        final int i4 = DialogTheme.ACCENT_DIM;
        final Function0<GradientDrawable> function0 = new Function0<GradientDrawable>() { // from class: com.bood.hook.FloatingUI$addFloatingButton$makeExpandedBg$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(0);
            }

            /* JADX WARN: Can't rename method to resolve collision */
            @Override // kotlin.jvm.functions.Function0
            public final GradientDrawable invoke() {
                int dp2px4;
                GradientDrawable gradientDrawable = new GradientDrawable();
                int i5 = i3;
                Activity activity3 = activity;
                int i6 = i4;
                gradientDrawable.setShape(1);
                gradientDrawable.setColor(i5);
                dp2px4 = FloatingUI.INSTANCE.dp2px(activity3, 1.0f);
                gradientDrawable.setStroke(dp2px4, i6);
                return gradientDrawable;
            }
        };
        final Drawable loadFloatingIcon = loadFloatingIcon(activity, dp2px, dp2px(activity2, 8.0f));
        final boolean z = loadFloatingIcon != null;
        final TextView textView = new TextView(activity2);
        textView.setTag("llhook_floating_btn");
        if (z) {
            textView.setText("");
            textView.setBackground(loadFloatingIcon);
        } else {
            textView.setText("蓝");
            textView.setTextColor(-1);
            textView.setTextSize(16.0f);
            textView.setTypeface(null, 1);
            textView.setGravity(17);
            textView.setIncludeFontPadding(false);
            textView.setBackground(function0.invoke());
        }
        textView.setElevation(INSTANCE.dp2px(activity2, 4.0f));
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(dp2px, dp2px);
        layoutParams.gravity = 8388629;
        layoutParams.setMarginEnd(30);
        textView.setLayoutParams(layoutParams);
        final Ref.BooleanRef booleanRef = new Ref.BooleanRef();
        final Ref.FloatRef floatRef = new Ref.FloatRef();
        final Ref.FloatRef floatRef2 = new Ref.FloatRef();
        final Ref.BooleanRef booleanRef2 = new Ref.BooleanRef();
        final Ref.FloatRef floatRef3 = new Ref.FloatRef();
        final Ref.FloatRef floatRef4 = new Ref.FloatRef();
        textView.setOnTouchListener(new View.OnTouchListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda20
            @Override // android.view.View.OnTouchListener
            public final boolean onTouch(View view, MotionEvent motionEvent) {
                boolean addFloatingButton$lambda$17;
                addFloatingButton$lambda$17 = FloatingUI.addFloatingButton$lambda$17(Ref.BooleanRef.this, activity, floatRef, floatRef2, floatRef3, floatRef4, booleanRef2, dp2px2, i, dp2px, i2, z, textView, loadFloatingIcon, function0, dp2px3, isDarkMode, view, motionEvent);
                return addFloatingButton$lambda$17;
            }
        });
        viewGroup.addView(textView);
    }

    private static final void addFloatingButton$expandButton(Ref.BooleanRef booleanRef, boolean z, TextView textView, Drawable drawable, Function0<? extends GradientDrawable> function0, int i, Activity activity) {
        booleanRef.element = false;
        if (z) {
            textView.setText("");
            textView.setBackground(drawable);
        } else {
            textView.setText("蓝");
            textView.setTextSize(16.0f);
            textView.setTypeface(null, 1);
            textView.setTextColor(-1);
            textView.setBackground(function0.invoke());
        }
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(i, i);
        layoutParams.gravity = 8388629;
        textView.setLayoutParams(layoutParams);
        textView.setElevation(INSTANCE.dp2px(activity, 4.0f));
    }

    private static final void addFloatingButton$collapseButton(Ref.BooleanRef booleanRef, TextView textView, int i, int i2, int i3, Activity activity, boolean z, boolean z2) {
        booleanRef.element = true;
        textView.setText("");
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(i, i2);
        layoutParams.gravity = 8388629;
        textView.setLayoutParams(layoutParams);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setShape(0);
        gradientDrawable.setCornerRadius(INSTANCE.dp2px(activity, 4.0f));
        gradientDrawable.setColor(z ? -867332865 : -1286763265);
        textView.setBackground(gradientDrawable);
        textView.setElevation(0.0f);
        textView.animate().x(z2 ? (-i2) + i : i3 - i).setDuration(200L).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean addFloatingButton$lambda$17(Ref.BooleanRef isCollapsed, Activity activity, Ref.FloatRef dX, Ref.FloatRef dY, Ref.FloatRef downX, Ref.FloatRef downY, Ref.BooleanRef isDragging, int i, int i2, int i3, int i4, boolean z, TextView floatingBtn, Drawable drawable, Function0 makeExpandedBg, int i5, boolean z2, View view, MotionEvent motionEvent) {
        Intrinsics.checkNotNullParameter(isCollapsed, "$isCollapsed");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dX, "$dX");
        Intrinsics.checkNotNullParameter(dY, "$dY");
        Intrinsics.checkNotNullParameter(downX, "$downX");
        Intrinsics.checkNotNullParameter(downY, "$downY");
        Intrinsics.checkNotNullParameter(isDragging, "$isDragging");
        Intrinsics.checkNotNullParameter(floatingBtn, "$floatingBtn");
        Intrinsics.checkNotNullParameter(makeExpandedBg, "$makeExpandedBg");
        int action = motionEvent.getAction();
        if (action != 0) {
            if (action != 1) {
                if (action == 2 && (Math.abs(motionEvent.getRawX() - downX.element) > 10.0f || Math.abs(motionEvent.getRawY() - downY.element) > 10.0f)) {
                    isDragging.element = true;
                    view.animate().x(motionEvent.getRawX() + dX.element).y(motionEvent.getRawY() + dY.element).setDuration(0L).start();
                }
            } else if (!isDragging.element) {
                FloatingUI floatingUI = INSTANCE;
                floatingUI.checkAndShowGroupPrompt$app_release(activity);
                floatingUI.showMenuDialog(activity);
            } else {
                float x = view.getX();
                float y = view.getY();
                float f = i;
                boolean z3 = x < f;
                int i6 = i2 - i3;
                boolean z4 = x > ((float) (i6 - i));
                boolean z5 = y < f;
                int i7 = i4 - i3;
                boolean z6 = y > ((float) (i7 - i));
                if (z3 || z4) {
                    addFloatingButton$collapseButton(isCollapsed, floatingBtn, i5, i3, i2, activity, z2, z3);
                } else if (z5) {
                    view.animate().y(0.0f).setDuration(200L).start();
                } else if (z6) {
                    view.animate().y(i7).setDuration(200L).start();
                } else if (x + (i3 / 2) < i2 / 2) {
                    view.animate().x(0.0f).setDuration(200L).start();
                } else {
                    view.animate().x(i6).setDuration(200L).start();
                }
            }
        } else {
            if (isCollapsed.element) {
                addFloatingButton$expandButton(isCollapsed, z, floatingBtn, drawable, makeExpandedBg, i3, activity);
                FloatingUI floatingUI2 = INSTANCE;
                floatingUI2.checkAndShowGroupPrompt$app_release(activity);
                floatingUI2.showMenuDialog(activity);
                return true;
            }
            dX.element = view.getX() - motionEvent.getRawX();
            dY.element = view.getY() - motionEvent.getRawY();
            downX.element = motionEvent.getRawX();
            downY.element = motionEvent.getRawY();
            isDragging.element = false;
        }
        return true;
    }

    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r1v43, types: [T, android.app.AlertDialog] */
    private final void showMenuDialog(final Activity activity) {
        switchMap.clear();
        Activity activity2 = activity;
        boolean isDarkMode = isDarkMode(activity2);
        final int dp2px = dp2px(activity2, 15.0f);
        int dp2px2 = dp2px(activity2, 10.0f);
        int parseColor = Color.parseColor(isDarkMode ? "#141416" : "#F2F4F7");
        int parseColor2 = isDarkMode ? Color.parseColor("#1E1E1E") : -1;
        final int parseColor3 = Color.parseColor(isDarkMode ? "#E6E6E6" : "#222222");
        final int parseColor4 = Color.parseColor(isDarkMode ? "#2A2A2A" : "#EEEEEE");
        LinearLayout linearLayout = new LinearLayout(activity2);
        linearLayout.setOrientation(1);
        linearLayout.setPadding(dp2px, dp2px2, dp2px, dp2px2);
        linearLayout.setBackgroundColor(parseColor);
        final int i = DialogTheme.ACCENT;
        Function1<String, LinearLayout> function1 = new Function1<String, LinearLayout>() { // from class: com.bood.hook.FloatingUI$showMenuDialog$makeSection$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(1);
            }

            @Override // kotlin.jvm.functions.Function1
            public final LinearLayout invoke(String sectionTitle) {
                int dp2px3;
                int dp2px4;
                int dp2px5;
                int dp2px6;
                int dp2px7;
                int dp2px8;
                int dp2px9;
                Intrinsics.checkNotNullParameter(sectionTitle, "sectionTitle");
                LinearLayout linearLayout2 = new LinearLayout(activity);
                Activity activity3 = activity;
                int i2 = dp2px;
                int i3 = i;
                int i4 = parseColor3;
                linearLayout2.setOrientation(0);
                linearLayout2.setGravity(16);
                Activity activity4 = activity3;
                dp2px3 = FloatingUI.INSTANCE.dp2px(activity4, 4.0f);
                dp2px4 = FloatingUI.INSTANCE.dp2px(activity4, 14.0f);
                dp2px5 = FloatingUI.INSTANCE.dp2px(activity4, 8.0f);
                linearLayout2.setPadding(dp2px3, dp2px4, i2, dp2px5);
                View view = new View(activity4);
                GradientDrawable gradientDrawable = new GradientDrawable();
                gradientDrawable.setColor(i3);
                dp2px6 = FloatingUI.INSTANCE.dp2px(activity4, 2.0f);
                gradientDrawable.setCornerRadius(dp2px6);
                view.setBackground(gradientDrawable);
                dp2px7 = FloatingUI.INSTANCE.dp2px(activity4, 3.0f);
                dp2px8 = FloatingUI.INSTANCE.dp2px(activity4, 14.0f);
                LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(dp2px7, dp2px8);
                dp2px9 = FloatingUI.INSTANCE.dp2px(activity4, 8.0f);
                layoutParams.setMarginEnd(dp2px9);
                view.setLayoutParams(layoutParams);
                linearLayout2.addView(view);
                TextView textView = new TextView(activity4);
                textView.setText(sectionTitle);
                textView.setTextSize(13.0f);
                textView.setTypeface(null, 1);
                textView.setTextColor(i4);
                linearLayout2.addView(textView);
                return linearLayout2;
            }
        };
        Function0<View> function0 = new Function0<View>() { // from class: com.bood.hook.FloatingUI$showMenuDialog$makeDivider$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(0);
            }

            /* JADX WARN: Can't rename method to resolve collision */
            @Override // kotlin.jvm.functions.Function0
            public final View invoke() {
                int dp2px3;
                int dp2px4;
                int dp2px5;
                View view = new View(activity);
                int i2 = parseColor4;
                Activity activity3 = activity;
                view.setBackgroundColor(i2);
                Activity activity4 = activity3;
                dp2px3 = FloatingUI.INSTANCE.dp2px(activity4, 1.0f);
                LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, dp2px3);
                dp2px4 = FloatingUI.INSTANCE.dp2px(activity4, 8.0f);
                layoutParams.topMargin = dp2px4;
                dp2px5 = FloatingUI.INSTANCE.dp2px(activity4, 4.0f);
                layoutParams.bottomMargin = dp2px5;
                view.setLayoutParams(layoutParams);
                return view;
            }
        };
        linearLayout.addView(function1.invoke("辅助与净化"));
        linearLayout.addView(createSwitch(activity2, "净化页面（含启动/信息流广告）", "switch_remove_ads"));
        linearLayout.addView(createSwitch(activity2, "隐藏\"发现\"Tab", "switch_hide_discover_tab"));
        linearLayout.addView(createSwitch(activity2, "隐藏呼唤界面", "switch_hide_hello_layout"));
        linearLayout.addView(createSwitch(activity2, "隐藏推荐直播", "switch_hide_recommend_view"));
        linearLayout.addView(createSwitch(activity2, "隐藏语音聊天室", "switch_hide_voice_room"));
        linearLayout.addView(createSwitch(activity2, "拦截直播请求", "switch_block_live"));
        linearLayout.addView(createSwitch(activity2, "禁止事件日志跟踪", "switch_block_event_track"));
        linearLayout.addView(function0.invoke());
        linearLayout.addView(function1.invoke("隐私与特权"));
        linearLayout.addView(createSwitch(activity2, "消息防撤回", "switch_anti_recall"));
        linearLayout.addView(createSwitch(activity2, "闪照转照片", "switch_flash_photo"));
        linearLayout.addView(createSwitch(activity2, "去除截屏限制", "switch_screenshot"));
        linearLayout.addView(createSwitch(activity2, "悄悄查看", "switch_read_receipt"));
        linearLayout.addView(createSwitch(activity2, "查看私密相册", "switch_private_photo"));
        linearLayout.addView(createSwitch(activity2, "解锁本地VIP", "switch_local_vip"));
        linearLayout.addView(function0.invoke());
        linearLayout.addView(function1.invoke("定位服务"));
        linearLayout.addView(createSwitch(activity2, "虚拟定位", "switch_virtual_location"));
        linearLayout.addView(createSwitch(activity2, "位置追踪(计算速度快)", "switch_track"));
        linearLayout.addView(createSwitch(activity2, "物理追踪(定位可能更稳定)", "switch_physical_track"));
        linearLayout.addView(function0.invoke());
        linearLayout.addView(function1.invoke("风控控制"));
        linearLayout.addView(createSwitch(activity2, "伪装设备指纹", "switch_device_fake"));
        linearLayout.addView(createSwitch(activity2, "清空返回值", "switch_device_empty"));
        linearLayout.addView(createSwitch(activity2, "拦截机器码上传", "switch_device_intercept"));
        linearLayout.addView(function0.invoke());
        linearLayout.addView(function1.invoke("其他功能"));
        linearLayout.addView(createSwitch(activity2, "别想玩消失", "switch_no_disappear"));
        linearLayout.addView(createSwitch(activity2, "解除黑名单查看限制", "switch_blacklist_unlock"));
        linearLayout.addView(createSwitch(activity2, "净化\"我的\"页面", "switch_clean_mine_page"));
        linearLayout.addView(createSwitch(activity2, "移除VIP版块", "switch_hide_vip_section"));
        linearLayout.addView(createSwitch(activity2, "长按\"我的\"跳转黑名单", "switch_blacklist_quick_jump"));
        linearLayout.addView(createSwitch(activity2, "显示注册时间", "switch_show_register_time"));
        linearLayout.addView(createSwitch(activity2, "寻找目标", "switch_find_target"));
        linearLayout.addView(createSwitchWithClick(activity2, "痒了也不找你", "switch_skip_users", new Function0<Unit>() { // from class: com.bood.hook.FloatingUI$showMenuDialog$1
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
                SkipUsersHook.INSTANCE.showModeDialog(activity);
            }
        }, new Function0<Unit>() { // from class: com.bood.hook.FloatingUI$showMenuDialog$2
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
                SkipUsersHook.INSTANCE.showSkipListDialog(activity);
            }
        }));
        linearLayout.addView(function0.invoke());
        final Ref.ObjectRef objectRef = new Ref.ObjectRef();
        linearLayout.addView(function1.invoke("数据管理"));
        LinearLayout linearLayout2 = new LinearLayout(activity2);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(17);
        FloatingUI floatingUI = INSTANCE;
        linearLayout2.setPadding(dp2px, floatingUI.dp2px(activity2, 8.0f), dp2px, floatingUI.dp2px(activity2, 8.0f));
        linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        Button button = new Button(activity2);
        button.setText("备份聊天记录");
        button.setTextSize(13.0f);
        button.setTextColor(-1);
        button.setAllCaps(false);
        button.setTypeface(null, 1);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(DialogTheme.ACCENT);
        gradientDrawable.setCornerRadius(floatingUI.dp2px(activity2, 22.0f));
        button.setBackground(gradientDrawable);
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(0, floatingUI.dp2px(activity2, 42.0f), 1.0f);
        layoutParams.setMarginEnd(floatingUI.dp2px(activity2, 6.0f));
        button.setLayoutParams(layoutParams);
        button.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda22
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                FloatingUI.showMenuDialog$lambda$25$lambda$24(Ref.ObjectRef.this, activity, view);
            }
        });
        linearLayout2.addView(button);
        Button button2 = new Button(activity2);
        button2.setText("还原聊天记录");
        button2.setTextSize(13.0f);
        button2.setTextColor(-1);
        button2.setAllCaps(false);
        button2.setTypeface(null, 1);
        GradientDrawable gradientDrawable2 = new GradientDrawable();
        gradientDrawable2.setColor(Color.parseColor("#F2A93B"));
        gradientDrawable2.setCornerRadius(floatingUI.dp2px(activity2, 22.0f));
        button2.setBackground(gradientDrawable2);
        LinearLayout.LayoutParams layoutParams2 = new LinearLayout.LayoutParams(0, floatingUI.dp2px(activity2, 42.0f), 1.0f);
        layoutParams2.setMarginStart(floatingUI.dp2px(activity2, 6.0f));
        button2.setLayoutParams(layoutParams2);
        button2.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda23
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                FloatingUI.showMenuDialog$lambda$33$lambda$32(Ref.ObjectRef.this, activity, view);
            }
        });
        linearLayout2.addView(button2);
        linearLayout.addView(linearLayout2);
        LinearLayout linearLayout3 = new LinearLayout(activity2);
        linearLayout3.setOrientation(1);
        linearLayout3.setPadding(dp2px, floatingUI.dp2px(activity2, 8.0f), dp2px, floatingUI.dp2px(activity2, 8.0f));
        linearLayout3.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        Button button3 = new Button(activity2);
        button3.setText("打开地图精准选点");
        button3.setTextSize(15.0f);
        button3.setTextColor(-1);
        button3.setAllCaps(false);
        button3.setTypeface(null, 1);
        GradientDrawable gradientDrawable3 = new GradientDrawable();
        gradientDrawable3.setColor(Color.parseColor("#21B187"));
        gradientDrawable3.setCornerRadius(floatingUI.dp2px(activity2, 24.0f));
        button3.setBackground(gradientDrawable3);
        button3.setLayoutParams(new LinearLayout.LayoutParams(-1, floatingUI.dp2px(activity2, 46.0f)));
        button3.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda24
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                FloatingUI.showMenuDialog$lambda$37$lambda$36(Ref.ObjectRef.this, activity, view);
            }
        });
        linearLayout3.addView(button3);
        linearLayout.addView(linearLayout3);
        ScrollView scrollView = new ScrollView(activity2);
        scrollView.addView(linearLayout);
        int parseColor5 = Color.parseColor(isDarkMode ? "#E0E0E0" : "#333333");
        LinearLayout linearLayout4 = new LinearLayout(activity2);
        linearLayout4.setOrientation(0);
        linearLayout4.setGravity(16);
        linearLayout4.setPadding(floatingUI.dp2px(activity2, 22.0f), floatingUI.dp2px(activity2, 18.0f), floatingUI.dp2px(activity2, 16.0f), floatingUI.dp2px(activity2, 14.0f));
        linearLayout4.setBackgroundColor(parseColor2);
        View view = new View(activity2);
        GradientDrawable gradientDrawable4 = new GradientDrawable();
        gradientDrawable4.setColor(DialogTheme.ACCENT);
        gradientDrawable4.setCornerRadius(floatingUI.dp2px(activity2, 2.0f));
        view.setBackground(gradientDrawable4);
        LinearLayout.LayoutParams layoutParams3 = new LinearLayout.LayoutParams(floatingUI.dp2px(activity2, 4.0f), floatingUI.dp2px(activity2, 22.0f));
        layoutParams3.setMarginEnd(floatingUI.dp2px(activity2, 12.0f));
        view.setLayoutParams(layoutParams3);
        linearLayout4.addView(view);
        TextView textView = new TextView(activity2);
        textView.setText("蓝 设置");
        textView.setTextSize(19.0f);
        textView.setTextColor(parseColor5);
        textView.setTypeface(null, 1);
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        TextView textView2 = new TextView(activity2);
        textView2.setText("加群");
        textView2.setTextSize(12.0f);
        textView2.setTextColor(-1);
        textView2.setTypeface(null, 1);
        textView2.setGravity(17);
        textView2.setPadding(floatingUI.dp2px(activity2, 16.0f), floatingUI.dp2px(activity2, 7.0f), floatingUI.dp2px(activity2, 16.0f), floatingUI.dp2px(activity2, 7.0f));
        GradientDrawable gradientDrawable5 = new GradientDrawable();
        gradientDrawable5.setColor(DialogTheme.ACCENT);
        gradientDrawable5.setCornerRadius(floatingUI.dp2px(activity2, 16.0f));
        textView2.setBackground(gradientDrawable5);
        textView2.setClickable(true);
        textView2.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda25
            @Override // android.view.View.OnClickListener
            public final void onClick(View view2) {
                FloatingUI.showMenuDialog$lambda$47$lambda$45(activity, view2);
            }
        });
        textView2.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda26
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view2) {
                boolean showMenuDialog$lambda$47$lambda$46;
                showMenuDialog$lambda$47$lambda$46 = FloatingUI.showMenuDialog$lambda$47$lambda$46(activity, view2);
                return showMenuDialog$lambda$47$lambda$46;
            }
        });
        linearLayout4.addView(textView);
        linearLayout4.addView(textView2);
        ?? create = new AlertDialog.Builder(activity2, isDarkMode ? android.R.style.Theme.DeviceDefault.Dialog.Alert : 0).setCustomTitle(linearLayout4).setView(scrollView).setPositiveButton("重启软件生效", new DialogInterface.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda27
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                FloatingUI.showMenuDialog$lambda$48(activity, dialogInterface, i2);
            }
        }).setNegativeButton("关闭", (DialogInterface.OnClickListener) null).setOnDismissListener(new DialogInterface.OnDismissListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda28
            @Override // android.content.DialogInterface.OnDismissListener
            public final void onDismiss(DialogInterface dialogInterface) {
                FloatingUI.showMenuDialog$lambda$49(dialogInterface);
            }
        }).create();
        objectRef.element = create;
        create.show();
        DialogTheme.INSTANCE.style(create);
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showMenuDialog$lambda$25$lambda$24(Ref.ObjectRef dialogRef, final Activity activity, View view) {
        Intrinsics.checkNotNullParameter(dialogRef, "$dialogRef");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            AlertDialog alertDialog = (AlertDialog) dialogRef.element;
            if (alertDialog != null) {
                alertDialog.dismiss();
            }
            new Thread(new Runnable() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda4
                @Override // java.lang.Runnable
                public final void run() {
                    FloatingUI.showMenuDialog$lambda$25$lambda$24$lambda$23(activity);
                }
            }).start();
        } catch (Throwable th) {
            Toast.makeText(activity, "备份异常: " + th.getMessage(), 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$25$lambda$24$lambda$23(final Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        final String backup = ChatBackupHelper.INSTANCE.backup(activity);
        mainHandler.post(new Runnable() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda3
            @Override // java.lang.Runnable
            public final void run() {
                FloatingUI.showMenuDialog$lambda$25$lambda$24$lambda$23$lambda$22(backup, activity);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$25$lambda$24$lambda$23$lambda$22(String str, Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        if (str != null) {
            Toast.makeText(activity, "备份成功: " + str, 1).show();
        } else {
            Toast.makeText(activity, "备份失败，请查看日志", 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showMenuDialog$lambda$33$lambda$32(Ref.ObjectRef dialogRef, final Activity activity, View view) {
        Intrinsics.checkNotNullParameter(dialogRef, "$dialogRef");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            AlertDialog alertDialog = (AlertDialog) dialogRef.element;
            if (alertDialog != null) {
                alertDialog.dismiss();
            }
            DialogTheme.INSTANCE.style(DialogTheme.INSTANCE.builder(activity).setCustomTitle(DialogTheme.INSTANCE.titleView(activity, "还原聊天记录", "从备份目录恢复历史消息")).setMessage("将从备份目录还原聊天记录到当前账号。\n\n注意：此操作不会覆盖现有消息，只会添加缺失的消息。确认还原？").setPositiveButton("确认还原", new DialogInterface.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda11
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    FloatingUI.showMenuDialog$lambda$33$lambda$32$lambda$30(activity, dialogInterface, i);
                }
            }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
        } catch (Throwable th) {
            Toast.makeText(activity, "还原异常: " + th.getMessage(), 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$33$lambda$32$lambda$30(final Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        new Thread(new Runnable() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                FloatingUI.showMenuDialog$lambda$33$lambda$32$lambda$30$lambda$29(activity);
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$33$lambda$32$lambda$30$lambda$29(final Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        final String restore$default = ChatBackupHelper.restore$default(ChatBackupHelper.INSTANCE, activity, null, 2, null);
        mainHandler.post(new Runnable() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda5
            @Override // java.lang.Runnable
            public final void run() {
                FloatingUI.showMenuDialog$lambda$33$lambda$32$lambda$30$lambda$29$lambda$28(restore$default, activity);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$33$lambda$32$lambda$30$lambda$29$lambda$28(String str, Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        if (str != null) {
            Toast.makeText(activity, "还原完成: " + str, 1).show();
        } else {
            Toast.makeText(activity, "还原失败，请查看日志", 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showMenuDialog$lambda$37$lambda$36(Ref.ObjectRef dialogRef, Activity activity, View view) {
        Intrinsics.checkNotNullParameter(dialogRef, "$dialogRef");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            AlertDialog alertDialog = (AlertDialog) dialogRef.element;
            if (alertDialog != null) {
                alertDialog.dismiss();
            }
            MapOverlay.INSTANCE.showMap(activity, (r14 & 2) != 0 ? 0.0d : 0.0d, (r14 & 4) != 0 ? 0.0d : 0.0d);
        } catch (Throwable th) {
            Toast.makeText(activity, "地图唤起失败：" + th.getMessage(), 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$47$lambda$45(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            Intent addFlags = new Intent("android.intent.action.VIEW", Uri.parse(TG_GROUP_URL)).addFlags(268435456);
            Intrinsics.checkNotNullExpressionValue(addFlags, "addFlags(...)");
            activity.startActivity(addFlags);
        } catch (Throwable unused) {
            INSTANCE.copyGroupUrl(activity);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showMenuDialog$lambda$47$lambda$46(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.copyGroupUrl(activity);
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$48(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.restartHostApp(activity);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMenuDialog$lambda$49(DialogInterface dialogInterface) {
        switchMap.clear();
    }

    /* JADX WARN: Can't wrap try/catch for region: R(112:6|(1:8)(1:271)|(3:10|(1:12)(1:269)|(109:14|15|(1:17)(1:268)|18|19|20|(1:22)(2:264|265)|(1:24)(1:263)|25|37|38|(1:40)(1:261)|(3:42|(1:44)(1:259)|(99:46|47|48|49|50|52|53|54|55|56|57|58|59|60|(5:62|(1:64)(1:80)|(3:66|(1:68)(1:75)|(2:70|71))|76|77)|81|82|(1:84)|85|(1:87)(1:247)|88|(1:90)(1:246)|91|92|(1:94)(1:245)|95|96|97|98|99|100|101|102|103|104|105|106|107|108|(2:227|228)(1:110)|111|(1:113)(1:226)|114|(1:116)(1:225)|117|(1:119)(1:224)|120|(1:122)(1:223)|123|(1:125)(1:222)|126|127|128|129|130|(1:132)(1:219)|133|(1:135)(1:218)|136|(1:138)(1:217)|139|(1:141)(1:216)|142|143|144|145|146|147|148|149|150|151|(1:153)(1:208)|154|(1:156)(1:207)|157|(2:159|160)(1:206)|161|162|163|164|165|166|167|(3:169|170|171)(1:197)|172|(1:174)|175|(1:177)(1:194)|178|(1:180)(1:193)|181|182|(3:184|185|186)(1:190)|187|32|(1:34)|35|36))|260|50|52|53|54|55|56|57|58|59|60|(0)|81|82|(0)|85|(0)(0)|88|(0)(0)|91|92|(0)(0)|95|96|97|98|99|100|101|102|103|104|105|106|107|108|(0)(0)|111|(0)(0)|114|(0)(0)|117|(0)(0)|120|(0)(0)|123|(0)(0)|126|127|128|129|130|(0)(0)|133|(0)(0)|136|(0)(0)|139|(0)(0)|142|143|144|145|146|147|148|149|150|151|(0)(0)|154|(0)(0)|157|(0)(0)|161|162|163|164|165|166|167|(0)(0)|172|(0)|175|(0)(0)|178|(0)(0)|181|182|(0)(0)|187|32|(0)|35|36))|270|15|(0)(0)|18|19|20|(0)(0)|(0)(0)|25|37|38|(0)(0)|(0)|260|50|52|53|54|55|56|57|58|59|60|(0)|81|82|(0)|85|(0)(0)|88|(0)(0)|91|92|(0)(0)|95|96|97|98|99|100|101|102|103|104|105|106|107|108|(0)(0)|111|(0)(0)|114|(0)(0)|117|(0)(0)|120|(0)(0)|123|(0)(0)|126|127|128|129|130|(0)(0)|133|(0)(0)|136|(0)(0)|139|(0)(0)|142|143|144|145|146|147|148|149|150|151|(0)(0)|154|(0)(0)|157|(0)(0)|161|162|163|164|165|166|167|(0)(0)|172|(0)|175|(0)(0)|178|(0)(0)|181|182|(0)(0)|187|32|(0)|35|36) */
    /* JADX WARN: Code restructure failed: missing block: B:191:0x0b71, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:198:0x0b74, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:200:0x0b77, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:201:0x0b8c, code lost:
    
        r11 = r8;
     */
    /* JADX WARN: Code restructure failed: missing block: B:210:0x0b79, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:211:0x0b7a, code lost:
    
        r4 = -1;
     */
    /* JADX WARN: Code restructure failed: missing block: B:212:0x0b80, code lost:
    
        r35 = r25;
        r15 = r7;
        r11 = r8;
     */
    /* JADX WARN: Code restructure failed: missing block: B:214:0x0b7c, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:215:0x0b7d, code lost:
    
        r4 = -1;
     */
    /* JADX WARN: Code restructure failed: missing block: B:221:0x0b7f, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:229:0x0b87, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:230:0x0b88, code lost:
    
        r35 = r25;
        r15 = r7;
     */
    /* JADX WARN: Code restructure failed: missing block: B:232:0x0b8f, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:233:0x0b90, code lost:
    
        r11 = r8;
     */
    /* JADX WARN: Code restructure failed: missing block: B:234:0x0b9f, code lost:
    
        r35 = r25;
        r15 = r7;
     */
    /* JADX WARN: Code restructure failed: missing block: B:237:0x0b92, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:238:0x0b93, code lost:
    
        r11 = r8;
        r28 = r13;
        r35 = r25;
        r15 = r7;
     */
    /* JADX WARN: Code restructure failed: missing block: B:239:0x0b9b, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:240:0x0b9c, code lost:
    
        r11 = r8;
        r28 = r13;
     */
    /* JADX WARN: Code restructure failed: missing block: B:249:0x0ba4, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:250:0x0ba5, code lost:
    
        r15 = r7;
        r11 = r8;
        r4 = -1;
        r28 = r13;
        r35 = r25;
     */
    /* JADX WARN: Code restructure failed: missing block: B:262:0x013e, code lost:
    
        r25 = r5;
     */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:110:0x03fc A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:113:0x044c A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:116:0x0549 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:119:0x058f  */
    /* JADX WARN: Removed duplicated region for block: B:122:0x0598 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:125:0x05ae A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:132:0x0653 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:135:0x0699  */
    /* JADX WARN: Removed duplicated region for block: B:138:0x06a2 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:141:0x06b8 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:153:0x07c9 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:156:0x0854 A[Catch: all -> 0x03f2, TRY_ENTER, TRY_LEAVE, TryCatch #9 {all -> 0x03f2, blocks: (B:228:0x03eb, B:113:0x044c, B:116:0x0549, B:122:0x0598, B:125:0x05ae, B:132:0x0653, B:138:0x06a2, B:141:0x06b8, B:153:0x07c9, B:156:0x0854, B:160:0x08ac), top: B:227:0x03eb }] */
    /* JADX WARN: Removed duplicated region for block: B:159:0x08aa  */
    /* JADX WARN: Removed duplicated region for block: B:169:0x0958  */
    /* JADX WARN: Removed duplicated region for block: B:174:0x099d A[Catch: all -> 0x095e, TRY_ENTER, TRY_LEAVE, TryCatch #19 {all -> 0x095e, blocks: (B:171:0x095a, B:174:0x099d, B:177:0x09ce, B:180:0x0a45), top: B:170:0x095a }] */
    /* JADX WARN: Removed duplicated region for block: B:177:0x09ce A[Catch: all -> 0x095e, TRY_ENTER, TRY_LEAVE, TryCatch #19 {all -> 0x095e, blocks: (B:171:0x095a, B:174:0x099d, B:177:0x09ce, B:180:0x0a45), top: B:170:0x095a }] */
    /* JADX WARN: Removed duplicated region for block: B:17:0x004c  */
    /* JADX WARN: Removed duplicated region for block: B:180:0x0a45 A[Catch: all -> 0x095e, TRY_ENTER, TRY_LEAVE, TryCatch #19 {all -> 0x095e, blocks: (B:171:0x095a, B:174:0x099d, B:177:0x09ce, B:180:0x0a45), top: B:170:0x095a }] */
    /* JADX WARN: Removed duplicated region for block: B:184:0x0aa3 A[Catch: all -> 0x0b74, TRY_LEAVE, TryCatch #11 {all -> 0x0b74, blocks: (B:167:0x0916, B:172:0x0964, B:175:0x09a0, B:178:0x09db, B:181:0x0a52, B:184:0x0aa3, B:193:0x0a4c, B:194:0x09d5), top: B:166:0x0916 }] */
    /* JADX WARN: Removed duplicated region for block: B:190:0x0b07 A[Catch: all -> 0x0b71, TryCatch #8 {all -> 0x0b71, blocks: (B:186:0x0ab9, B:187:0x0b6a, B:190:0x0b07), top: B:182:0x0aa1 }] */
    /* JADX WARN: Removed duplicated region for block: B:193:0x0a4c A[Catch: all -> 0x0b74, TRY_ENTER, TryCatch #11 {all -> 0x0b74, blocks: (B:167:0x0916, B:172:0x0964, B:175:0x09a0, B:178:0x09db, B:181:0x0a52, B:184:0x0aa3, B:193:0x0a4c, B:194:0x09d5), top: B:166:0x0916 }] */
    /* JADX WARN: Removed duplicated region for block: B:194:0x09d5 A[Catch: all -> 0x0b74, TRY_ENTER, TryCatch #11 {all -> 0x0b74, blocks: (B:167:0x0916, B:172:0x0964, B:175:0x09a0, B:178:0x09db, B:181:0x0a52, B:184:0x0aa3, B:193:0x0a4c, B:194:0x09d5), top: B:166:0x0916 }] */
    /* JADX WARN: Removed duplicated region for block: B:197:0x0962  */
    /* JADX WARN: Removed duplicated region for block: B:206:0x08b0  */
    /* JADX WARN: Removed duplicated region for block: B:207:0x085b A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:208:0x07d0 A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:216:0x06bf A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:217:0x06a7 A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:218:0x069b  */
    /* JADX WARN: Removed duplicated region for block: B:219:0x065a A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:222:0x05b5 A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:223:0x059d A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:224:0x0591  */
    /* JADX WARN: Removed duplicated region for block: B:225:0x0550 A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:226:0x0453 A[Catch: all -> 0x0b87, TRY_ENTER, TryCatch #3 {all -> 0x0b87, blocks: (B:108:0x03ab, B:111:0x0402, B:114:0x0459, B:117:0x0556, B:120:0x0593, B:123:0x05a1, B:126:0x05bb, B:130:0x062c, B:133:0x0660, B:136:0x069d, B:139:0x06ab, B:142:0x06c5, B:146:0x0732, B:151:0x076e, B:154:0x07d6, B:157:0x0861, B:161:0x08b2, B:207:0x085b, B:208:0x07d0, B:216:0x06bf, B:217:0x06a7, B:219:0x065a, B:222:0x05b5, B:223:0x059d, B:225:0x0550, B:226:0x0453, B:110:0x03fc), top: B:107:0x03ab }] */
    /* JADX WARN: Removed duplicated region for block: B:227:0x03eb A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:22:0x0097  */
    /* JADX WARN: Removed duplicated region for block: B:245:0x02f8 A[Catch: all -> 0x0bad, TRY_ENTER, TryCatch #5 {all -> 0x0bad, blocks: (B:56:0x0165, B:60:0x016b, B:81:0x0210, B:85:0x024b, B:88:0x0289, B:91:0x02ea, B:95:0x02fc, B:245:0x02f8, B:247:0x0283, B:257:0x0140), top: B:256:0x0140 }] */
    /* JADX WARN: Removed duplicated region for block: B:246:0x02e8  */
    /* JADX WARN: Removed duplicated region for block: B:247:0x0283 A[Catch: all -> 0x0bad, TRY_ENTER, TryCatch #5 {all -> 0x0bad, blocks: (B:56:0x0165, B:60:0x016b, B:81:0x0210, B:85:0x024b, B:88:0x0289, B:91:0x02ea, B:95:0x02fc, B:245:0x02f8, B:247:0x0283, B:257:0x0140), top: B:256:0x0140 }] */
    /* JADX WARN: Removed duplicated region for block: B:24:0x00a5  */
    /* JADX WARN: Removed duplicated region for block: B:261:0x00cb  */
    /* JADX WARN: Removed duplicated region for block: B:263:0x00a8 A[Catch: all -> 0x0bb5, TryCatch #12 {all -> 0x0bb5, blocks: (B:25:0x00b1, B:263:0x00a8, B:265:0x009a), top: B:264:0x009a }] */
    /* JADX WARN: Removed duplicated region for block: B:264:0x009a A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:268:0x0053  */
    /* JADX WARN: Removed duplicated region for block: B:34:0x0bf4  */
    /* JADX WARN: Removed duplicated region for block: B:40:0x00c9  */
    /* JADX WARN: Removed duplicated region for block: B:42:0x00ce  */
    /* JADX WARN: Removed duplicated region for block: B:62:0x0185  */
    /* JADX WARN: Removed duplicated region for block: B:84:0x0248 A[Catch: all -> 0x01ab, TRY_ENTER, TRY_LEAVE, TryCatch #4 {all -> 0x01ab, blocks: (B:71:0x0199, B:84:0x0248, B:87:0x027c, B:94:0x02f3), top: B:70:0x0199 }] */
    /* JADX WARN: Removed duplicated region for block: B:87:0x027c A[Catch: all -> 0x01ab, TRY_ENTER, TRY_LEAVE, TryCatch #4 {all -> 0x01ab, blocks: (B:71:0x0199, B:84:0x0248, B:87:0x027c, B:94:0x02f3), top: B:70:0x0199 }] */
    /* JADX WARN: Removed duplicated region for block: B:90:0x02e6  */
    /* JADX WARN: Removed duplicated region for block: B:94:0x02f3 A[Catch: all -> 0x01ab, TRY_ENTER, TRY_LEAVE, TryCatch #4 {all -> 0x01ab, blocks: (B:71:0x0199, B:84:0x0248, B:87:0x027c, B:94:0x02f3), top: B:70:0x0199 }] */
    /* JADX WARN: Type inference failed for: r4v13 */
    /* JADX WARN: Type inference failed for: r4v135, types: [android.view.View$OnClickListener, com.bood.hook.FloatingUI$$ExternalSyntheticLambda16] */
    /* JADX WARN: Type inference failed for: r4v136 */
    /* JADX WARN: Type inference failed for: r4v137 */
    /* JADX WARN: Type inference failed for: r4v138 */
    /* JADX WARN: Type inference failed for: r4v144 */
    /* JADX WARN: Type inference failed for: r4v3 */
    /* JADX WARN: Type inference failed for: r4v4 */
    /* JADX WARN: Type inference failed for: r4v49 */
    /* JADX WARN: Type inference failed for: r4v5 */
    /* JADX WARN: Type inference failed for: r4v50 */
    /* JADX WARN: Type inference failed for: r4v81 */
    /* JADX WARN: Type inference failed for: r4v88 */
    /* JADX WARN: Type inference failed for: r5v5, types: [T, java.lang.Object] */
    /* JADX WARN: Type inference failed for: r6v23, types: [android.widget.Button] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void showAMapDialog(final android.app.Activity r37, double r38, double r40) {
        /*
            Method dump skipped, instructions count: 3084
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.FloatingUI.showAMapDialog(android.app.Activity, double, double):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$60$lambda$59(Dialog dialog, View view) {
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        dialog.dismiss();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$67(LinearLayout searchBar, Button searchToggleBtn, ScrollView suggestionScrollView, View view) {
        Intrinsics.checkNotNullParameter(searchBar, "$searchBar");
        Intrinsics.checkNotNullParameter(searchToggleBtn, "$searchToggleBtn");
        Intrinsics.checkNotNullParameter(suggestionScrollView, "$suggestionScrollView");
        if (searchBar.getVisibility() == 8) {
            searchBar.setVisibility(0);
            searchToggleBtn.setText("▼");
        } else {
            searchBar.setVisibility(8);
            suggestionScrollView.setVisibility(8);
            searchToggleBtn.setText("🔍");
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$91$lambda$90(LinearLayout coordInputLayout, Button this_apply, View view) {
        Intrinsics.checkNotNullParameter(coordInputLayout, "$coordInputLayout");
        Intrinsics.checkNotNullParameter(this_apply, "$this_apply");
        coordInputLayout.setVisibility(coordInputLayout.getVisibility() == 8 ? 0 : 8);
        this_apply.setText(coordInputLayout.getVisibility() == 0 ? "▼" : "📍");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$92(EditText latInput, EditText lngInput, Function3 moveCameraTo, LinearLayout coordInputLayout, Button coordToggleBtn, Activity activity, View view) {
        Intrinsics.checkNotNullParameter(latInput, "$latInput");
        Intrinsics.checkNotNullParameter(lngInput, "$lngInput");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Intrinsics.checkNotNullParameter(coordInputLayout, "$coordInputLayout");
        Intrinsics.checkNotNullParameter(coordToggleBtn, "$coordToggleBtn");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        String obj = StringsKt.trim((CharSequence) latInput.getText().toString()).toString();
        String obj2 = StringsKt.trim((CharSequence) lngInput.getText().toString()).toString();
        Double doubleOrNull = StringsKt.toDoubleOrNull(obj);
        Double doubleOrNull2 = StringsKt.toDoubleOrNull(obj2);
        if (doubleOrNull != null && doubleOrNull2 != null && doubleOrNull.doubleValue() >= -90.0d && doubleOrNull.doubleValue() <= 90.0d && doubleOrNull2.doubleValue() >= -180.0d && doubleOrNull2.doubleValue() <= 180.0d) {
            moveCameraTo.invoke(doubleOrNull, doubleOrNull2, Float.valueOf(20.0f));
            coordInputLayout.setVisibility(8);
            coordToggleBtn.setText("📍");
            return;
        }
        Toast.makeText(activity, "请输入有效的经纬度", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$93(Activity activity, EditText latInput, EditText lngInput, Function3 moveCameraTo, LinearLayout coordInputLayout, Button coordToggleBtn, View view) {
        String obj;
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(latInput, "$latInput");
        Intrinsics.checkNotNullParameter(lngInput, "$lngInput");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Intrinsics.checkNotNullParameter(coordInputLayout, "$coordInputLayout");
        Intrinsics.checkNotNullParameter(coordToggleBtn, "$coordToggleBtn");
        Object systemService = activity.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ClipData primaryClip = ((ClipboardManager) systemService).getPrimaryClip();
        if (primaryClip == null || primaryClip.getItemCount() <= 0) {
            return;
        }
        CharSequence text = primaryClip.getItemAt(0).getText();
        String obj2 = (text == null || (obj = text.toString()) == null) ? null : StringsKt.trim((CharSequence) obj).toString();
        if (obj2 == null || obj2.length() == 0) {
            return;
        }
        MatchResult find$default = Regex.find$default(new Regex("(-?\\d+\\.?\\d*)\\s*[,，\\s]\\s*(-?\\d+\\.?\\d*)"), obj2, 0, 2, null);
        if (find$default != null) {
            MatchResult.Destructured destructured = find$default.getDestructured();
            String str = destructured.getMatch().getGroupValues().get(1);
            String str2 = destructured.getMatch().getGroupValues().get(2);
            Double doubleOrNull = StringsKt.toDoubleOrNull(str);
            Double doubleOrNull2 = StringsKt.toDoubleOrNull(str2);
            if (doubleOrNull != null && doubleOrNull2 != null) {
                latInput.setText(str);
                lngInput.setText(str2);
                Toast.makeText(activity, "已解析坐标", 0).show();
                moveCameraTo.invoke(doubleOrNull, doubleOrNull2, Float.valueOf(20.0f));
                coordInputLayout.setVisibility(8);
                coordToggleBtn.setText("📍");
                return;
            }
            Toast.makeText(activity, "无法解析坐标", 0).show();
            return;
        }
        Toast.makeText(activity, "格式应为: 纬度,经度", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$101$lambda$100(Function0 getCenterCoordinate, Activity activity, View view) {
        Intrinsics.checkNotNullParameter(getCenterCoordinate, "$getCenterCoordinate");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Pair pair = (Pair) getCenterCoordinate.invoke();
        if (pair != null) {
            Config.INSTANCE.setCustomLocation(((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue(), activity);
            MapHelper.INSTANCE.showAddFavoriteDialog(activity, new Function0<Unit>() { // from class: com.bood.hook.FloatingUI$showAMapDialog$btnAddFav$1$3$1
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2() {
                }

                @Override // kotlin.jvm.functions.Function0
                public /* bridge */ /* synthetic */ Unit invoke() {
                    invoke2();
                    return Unit.INSTANCE;
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$105$lambda$104(Activity activity, final Function3 moveCameraTo, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        MapHelper.INSTANCE.showFavoriteListDialog(activity, new Function2<Double, Double, Unit>() { // from class: com.bood.hook.FloatingUI$showAMapDialog$btnListFav$1$3$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            /* JADX WARN: Multi-variable type inference failed */
            {
                super(2);
            }

            @Override // kotlin.jvm.functions.Function2
            public /* bridge */ /* synthetic */ Unit invoke(Double d, Double d2) {
                invoke(d.doubleValue(), d2.doubleValue());
                return Unit.INSTANCE;
            }

            public final void invoke(double d, double d2) {
                moveCameraTo.invoke(Double.valueOf(d), Double.valueOf(d2), Float.valueOf(15.0f));
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$110$lambda$109(Function0 getCenterCoordinate, Activity activity, Dialog dialog, View view) {
        Intrinsics.checkNotNullParameter(getCenterCoordinate, "$getCenterCoordinate");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        Pair pair = (Pair) getCenterCoordinate.invoke();
        if (pair != null) {
            Activity activity2 = activity;
            Config.INSTANCE.setCustomLocation(((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue(), activity2);
            activity.getSharedPreferences("llhook_blued_local_v2", 0).edit().putString("custom_lat", String.valueOf(((Number) pair.getFirst()).doubleValue())).putString("custom_lng", String.valueOf(((Number) pair.getSecond()).doubleValue())).putLong("master_timestamp", System.currentTimeMillis()).apply();
            MapHelper.INSTANCE.pushOfflineLocation(activity2, ((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue());
            Intent intent = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
            intent.putExtra("key", "custom_lat");
            intent.putExtra("value", String.valueOf(((Number) pair.getFirst()).doubleValue()));
            Intent intent2 = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
            intent2.putExtra("key", "custom_lng");
            intent2.putExtra("value", String.valueOf(((Number) pair.getSecond()).doubleValue()));
            activity.sendBroadcast(intent);
            activity.sendBroadcast(intent2);
            Toast.makeText(activity2, "已定位", 1).show();
            dialog.dismiss();
            return;
        }
        Toast.makeText(activity, "获取坐标失败", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$113$lambda$112(Dialog dialog, View view) {
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        dialog.dismiss();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAMapDialog$lambda$114(Ref.ObjectRef mapView, DialogInterface dialogInterface) {
        Intrinsics.checkNotNullParameter(mapView, "$mapView");
        if (mapView.element != 0) {
            try {
                XposedHelpers.callMethod(mapView.element, "onPause", new Object[0]);
            } catch (Throwable unused) {
            }
            try {
                XposedHelpers.callMethod(mapView.element, "onDestroy", new Object[0]);
            } catch (Throwable unused2) {
            }
        }
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }

    private final Switch createSwitch(final Context context, String title, final String prefKey) {
        boolean isDarkMode = isDarkMode(context);
        Switch r1 = new Switch(context);
        r1.setText(title);
        r1.setTextSize(15.0f);
        FloatingUI floatingUI = INSTANCE;
        r1.setPadding(floatingUI.dp2px(context, 4.0f), floatingUI.dp2px(context, 12.0f), 0, floatingUI.dp2px(context, 12.0f));
        r1.setTextColor(Color.parseColor(isDarkMode ? "#E6E6E6" : "#222222"));
        r1.setChecked(Config.INSTANCE.isFeatureEnabled(prefKey, context));
        floatingUI.tintSwitch(r1, isDarkMode);
        r1.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda21
            @Override // android.widget.CompoundButton.OnCheckedChangeListener
            public final void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                FloatingUI.createSwitch$lambda$117$lambda$116(prefKey, context, compoundButton, z);
            }
        });
        switchMap.put(prefKey, r1);
        return r1;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitch$lambda$117$lambda$116(String prefKey, Context context, CompoundButton compoundButton, boolean z) {
        Intrinsics.checkNotNullParameter(prefKey, "$prefKey");
        Intrinsics.checkNotNullParameter(context, "$context");
        Config.INSTANCE.setFeatureEnabled(prefKey, z, context);
        INSTANCE.onSwitchChanged(context, prefKey, z);
    }

    private final void tintSwitch(Switch sw, boolean dark) {
        try {
            int[][] iArr = {new int[]{android.R.attr.state_checked}, new int[0]};
            int[] iArr2 = new int[2];
            iArr2[0] = -11694849;
            iArr2[1] = Color.parseColor(dark ? "#BDBDBD" : "#FFFFFF");
            ColorStateList colorStateList = new ColorStateList(iArr, iArr2);
            int[][] iArr3 = {new int[]{android.R.attr.state_checked}, new int[0]};
            int[] iArr4 = new int[2];
            iArr4[0] = 1716358399;
            iArr4[1] = Color.parseColor(dark ? "#3A3A3A" : "#D0D0D0");
            ColorStateList colorStateList2 = new ColorStateList(iArr3, iArr4);
            sw.setThumbTintList(colorStateList);
            sw.setTrackTintList(colorStateList2);
        } catch (Throwable unused) {
        }
    }

    private final LinearLayout createSwitchWithClick(final Context context, String title, final String prefKey, final Function0<Unit> onClick, final Function0<Unit> onLongClick) {
        boolean isDarkMode = isDarkMode(context);
        LinearLayout linearLayout = new LinearLayout(context);
        linearLayout.setOrientation(0);
        linearLayout.setGravity(16);
        FloatingUI floatingUI = INSTANCE;
        linearLayout.setPadding(0, floatingUI.dp2px(context, 10.0f), 0, floatingUI.dp2px(context, 10.0f));
        linearLayout.setClickable(true);
        linearLayout.setLongClickable(true);
        linearLayout.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda6
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                FloatingUI.createSwitchWithClick$lambda$120$lambda$118(Function0.this, view);
            }
        });
        linearLayout.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda7
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean createSwitchWithClick$lambda$120$lambda$119;
                createSwitchWithClick$lambda$120$lambda$119 = FloatingUI.createSwitchWithClick$lambda$120$lambda$119(Function0.this, view);
                return createSwitchWithClick$lambda$120$lambda$119;
            }
        });
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(15.0f);
        textView.setTextColor(Color.parseColor(isDarkMode ? "#E6E6E6" : "#222222"));
        textView.setLayoutParams(new LinearLayout.LayoutParams(0, -2, 1.0f));
        linearLayout.addView(textView);
        Switch r8 = new Switch(context);
        r8.setChecked(Config.INSTANCE.isFeatureEnabled(prefKey, context));
        floatingUI.tintSwitch(r8, isDarkMode);
        r8.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.bood.hook.FloatingUI$$ExternalSyntheticLambda8
            @Override // android.widget.CompoundButton.OnCheckedChangeListener
            public final void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                FloatingUI.createSwitchWithClick$lambda$123$lambda$122(prefKey, context, compoundButton, z);
            }
        });
        switchMap.put(prefKey, r8);
        linearLayout.addView(r8);
        return linearLayout;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitchWithClick$lambda$120$lambda$118(Function0 onClick, View view) {
        Intrinsics.checkNotNullParameter(onClick, "$onClick");
        onClick.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean createSwitchWithClick$lambda$120$lambda$119(Function0 onLongClick, View view) {
        Intrinsics.checkNotNullParameter(onLongClick, "$onLongClick");
        onLongClick.invoke();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void createSwitchWithClick$lambda$123$lambda$122(String prefKey, Context context, CompoundButton compoundButton, boolean z) {
        Intrinsics.checkNotNullParameter(prefKey, "$prefKey");
        Intrinsics.checkNotNullParameter(context, "$context");
        Config.INSTANCE.setFeatureEnabled(prefKey, z, context);
        INSTANCE.onSwitchChanged(context, prefKey, z);
    }

    private final void onSwitchChanged(Context context, String prefKey, boolean isChecked) {
        View findViewById;
        if (Intrinsics.areEqual(prefKey, "switch_hide_discover_tab")) {
            Activity activity = context instanceof Activity ? (Activity) context : null;
            if (activity == null) {
                return;
            }
            try {
                int identifier = activity.getResources().getIdentifier("feed_badge_container", "id", activity.getPackageName());
                if (identifier == 0 || (findViewById = activity.findViewById(identifier)) == null) {
                    return;
                }
                findViewById.setVisibility(isChecked ? 8 : 0);
            } catch (Throwable th) {
                XposedBridge.log("llhook-FloatingUI: 切换发现Tab失败: " + th.getMessage());
            }
        }
    }

    private final void restartHostApp(Activity activity) {
        try {
            Toast.makeText(activity, "正在重启 Blued...", 0).show();
            Intent launchIntentForPackage = activity.getPackageManager().getLaunchIntentForPackage(activity.getPackageName());
            if (launchIntentForPackage != null) {
                launchIntentForPackage.addFlags(335577088);
                activity.startActivity(launchIntentForPackage);
                Process.killProcess(Process.myPid());
                System.exit(0);
                throw new RuntimeException("System.exit returned normally, while it was supposed to halt JVM.");
            }
            Toast.makeText(activity, "重启失败，请手动杀后台", 0).show();
        } catch (Exception unused) {
            Toast.makeText(activity, "重启异常，请手动杀后台", 0).show();
        }
    }
}
