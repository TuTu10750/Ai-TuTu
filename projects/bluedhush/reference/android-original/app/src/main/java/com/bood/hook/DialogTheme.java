package com.bood.hook;

import android.app.AlertDialog;
import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.util.TypedValue;
import android.view.View;
import android.view.Window;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import androidx.constraintlayout.widget.ConstraintLayout;
import kotlin.Metadata;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: DialogTheme.kt */
@Metadata(d1 = {"\u0000T\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0010\u0007\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\r\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\u0003\bÀ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u000e\u0010\t\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\u000e\u0010\f\u001a\u00020\r2\u0006\u0010\n\u001a\u00020\u000bJ\u000e\u0010\u000e\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\u000e\u0010\u000f\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\u0016\u0010\u0010\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\u0011\u001a\u00020\u0012J\u0016\u0010\u0013\u001a\u00020\u00122\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\u0011\u001a\u00020\u0012J\u000e\u0010\u0014\u001a\u00020\u00152\u0006\u0010\n\u001a\u00020\u000bJ\u0016\u0010\u0016\u001a\u00020\u00172\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\u0018\u001a\u00020\u0019J\u0016\u0010\u001a\u001a\u00020\u00172\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\u0018\u001a\u00020\u0019J\u000e\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\f\u001a\u00020\rJ\u0010\u0010\u001d\u001a\u00020\u001e2\b\u0010\u001f\u001a\u0004\u0018\u00010\u001cJ\u000e\u0010 \u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\u000e\u0010!\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\u000e\u0010\"\u001a\u00020\u00042\u0006\u0010\n\u001a\u00020\u000bJ\"\u0010#\u001a\u00020$2\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010%\u001a\u00020\u00192\n\b\u0002\u0010&\u001a\u0004\u0018\u00010\u0019R\u000e\u0010\u0003\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000¨\u0006'"}, d2 = {"Lcom/bood/hook/DialogTheme;", "", "()V", "ACCENT", "", "ACCENT_DIM", "DANGER", "NEUTRAL_DARK_TEXT", "NEUTRAL_LIGHT_TEXT", "bgColor", "context", "Landroid/content/Context;", "builder", "Landroid/app/AlertDialog$Builder;", "cardColor", "dividerColor", "dp2px", "dp", "", "dp2pxF", "isDark", "", "primaryPillButton", "Landroid/widget/TextView;", "label", "", "secondaryPillButton", "showStyled", "Landroid/app/AlertDialog;", "style", "", "dialog", "subColor", "themeRes", "titleColor", "titleView", "Landroid/view/View;", "title", "subtitle", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class DialogTheme {
    public static final int ACCENT = -11694849;
    public static final int ACCENT_DIM = -12616992;
    public static final int DANGER = -50384;
    public static final DialogTheme INSTANCE = new DialogTheme();
    public static final int NEUTRAL_DARK_TEXT = -4671304;
    public static final int NEUTRAL_LIGHT_TEXT = -10066330;

    private DialogTheme() {
    }

    public final boolean isDark(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    public final int themeRes(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert;
    }

    public final int bgColor(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? -14803426 : -1;
    }

    public final int cardColor(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? -13948117 : -526345;
    }

    public final int titleColor(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? -1644826 : -14540254;
    }

    public final int subColor(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? -6645094 : -6710887;
    }

    public final int dividerColor(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return isDark(context) ? -13421773 : -1118482;
    }

    public final AlertDialog.Builder builder(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        return new AlertDialog.Builder(context, themeRes(context));
    }

    public final void style(AlertDialog dialog) {
        if (dialog == null) {
            return;
        }
        try {
            Context context = dialog.getContext();
            Intrinsics.checkNotNullExpressionValue(context, "getContext(...)");
            int i = isDark(context) ? NEUTRAL_DARK_TEXT : NEUTRAL_LIGHT_TEXT;
            Button button = dialog.getButton(-1);
            if (button != null) {
                button.setTextColor(ACCENT);
                button.setAllCaps(false);
                button.setTypeface(button.getTypeface(), 1);
            }
            Button button2 = dialog.getButton(-2);
            if (button2 != null) {
                button2.setTextColor(i);
                button2.setAllCaps(false);
            }
            Button button3 = dialog.getButton(-3);
            if (button3 != null) {
                button3.setTextColor(i);
                button3.setAllCaps(false);
            }
            Window window = dialog.getWindow();
            if (window != null) {
                GradientDrawable gradientDrawable = new GradientDrawable();
                DialogTheme dialogTheme = INSTANCE;
                gradientDrawable.setColor(dialogTheme.bgColor(context));
                gradientDrawable.setCornerRadius(dialogTheme.dp2pxF(context, 18.0f));
                window.setBackgroundDrawable(gradientDrawable);
            }
        } catch (Throwable unused) {
        }
    }

    public final AlertDialog showStyled(AlertDialog.Builder builder) {
        Intrinsics.checkNotNullParameter(builder, "builder");
        AlertDialog create = builder.create();
        try {
            create.show();
        } catch (Throwable unused) {
        }
        style(create);
        Intrinsics.checkNotNull(create);
        return create;
    }

    public static /* synthetic */ View titleView$default(DialogTheme dialogTheme, Context context, CharSequence charSequence, CharSequence charSequence2, int i, Object obj) {
        if ((i & 4) != 0) {
            charSequence2 = null;
        }
        return dialogTheme.titleView(context, charSequence, charSequence2);
    }

    public final View titleView(final Context context, CharSequence title, CharSequence subtitle) {
        Intrinsics.checkNotNullParameter(context, "context");
        Intrinsics.checkNotNullParameter(title, "title");
        Function1<Float, Integer> function1 = new Function1<Float, Integer>() { // from class: com.bood.hook.DialogTheme$titleView$dp$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(1);
            }

            public final Integer invoke(float f) {
                return Integer.valueOf(DialogTheme.INSTANCE.dp2px(context, f));
            }

            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Integer invoke(Float f) {
                return invoke(f.floatValue());
            }
        };
        LinearLayout linearLayout = new LinearLayout(context);
        boolean z = true;
        linearLayout.setOrientation(1);
        Float valueOf = Float.valueOf(22.0f);
        linearLayout.setPadding(function1.invoke(valueOf).intValue(), function1.invoke(Float.valueOf(20.0f)).intValue(), function1.invoke(valueOf).intValue(), function1.invoke(Float.valueOf(8.0f)).intValue());
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setOrientation(0);
        linearLayout2.setGravity(16);
        View view = new View(context);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(ACCENT);
        DialogTheme dialogTheme = INSTANCE;
        gradientDrawable.setCornerRadius(dialogTheme.dp2pxF(context, 2.0f));
        view.setBackground(gradientDrawable);
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(function1.invoke(Float.valueOf(3.0f)).intValue(), function1.invoke(Float.valueOf(18.0f)).intValue());
        layoutParams.setMarginEnd(function1.invoke(Float.valueOf(10.0f)).intValue());
        view.setLayoutParams(layoutParams);
        TextView textView = new TextView(context);
        textView.setText(title);
        textView.setTextSize(17.0f);
        textView.setTextColor(dialogTheme.titleColor(context));
        textView.setTypeface(null, 1);
        linearLayout2.addView(view);
        linearLayout2.addView(textView);
        linearLayout.addView(linearLayout2);
        if (subtitle != null && subtitle.length() != 0) {
            z = false;
        }
        if (!z) {
            TextView textView2 = new TextView(context);
            textView2.setText(subtitle);
            textView2.setTextSize(12.0f);
            textView2.setTextColor(dialogTheme.subColor(context));
            LinearLayout.LayoutParams layoutParams2 = new LinearLayout.LayoutParams(-1, -2);
            layoutParams2.topMargin = function1.invoke(Float.valueOf(6.0f)).intValue();
            layoutParams2.setMarginStart(function1.invoke(Float.valueOf(13.0f)).intValue());
            textView2.setLayoutParams(layoutParams2);
            linearLayout.addView(textView2);
        }
        return linearLayout;
    }

    public final TextView primaryPillButton(Context context, CharSequence label) {
        Intrinsics.checkNotNullParameter(context, "context");
        Intrinsics.checkNotNullParameter(label, "label");
        TextView textView = new TextView(context);
        textView.setText(label);
        textView.setTextSize(15.0f);
        textView.setTextColor(-1);
        textView.setTypeface(null, 1);
        textView.setGravity(17);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(ACCENT);
        DialogTheme dialogTheme = INSTANCE;
        gradientDrawable.setCornerRadius(dialogTheme.dp2pxF(context, 24.0f));
        textView.setBackground(gradientDrawable);
        textView.setLayoutParams(new LinearLayout.LayoutParams(-1, dialogTheme.dp2px(context, 44.0f)));
        textView.setClickable(true);
        textView.setFocusable(true);
        textView.setElevation(dialogTheme.dp2pxF(context, 1.0f));
        return textView;
    }

    public final TextView secondaryPillButton(Context context, CharSequence label) {
        Intrinsics.checkNotNullParameter(context, "context");
        Intrinsics.checkNotNullParameter(label, "label");
        boolean isDark = isDark(context);
        TextView textView = new TextView(context);
        textView.setText(label);
        textView.setTextSize(14.0f);
        textView.setTextColor(ACCENT);
        textView.setTypeface(null, 1);
        textView.setGravity(17);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(isDark ? -14405312 : -1445377);
        DialogTheme dialogTheme = INSTANCE;
        gradientDrawable.setCornerRadius(dialogTheme.dp2pxF(context, 20.0f));
        textView.setBackground(gradientDrawable);
        textView.setLayoutParams(new LinearLayout.LayoutParams(-2, dialogTheme.dp2px(context, 36.0f)));
        textView.setPadding(dialogTheme.dp2px(context, 18.0f), 0, dialogTheme.dp2px(context, 18.0f), 0);
        textView.setClickable(true);
        textView.setFocusable(true);
        return textView;
    }

    public final int dp2px(Context context, float dp) {
        Intrinsics.checkNotNullParameter(context, "context");
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }

    public final float dp2pxF(Context context, float dp) {
        Intrinsics.checkNotNullParameter(context, "context");
        return TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
