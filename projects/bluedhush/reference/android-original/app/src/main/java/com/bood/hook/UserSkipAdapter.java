package com.bood.hook;

import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.widget.BaseAdapter;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.SkipUsersHook;
import com.bumptech.glide.Glide;
import de.robv.android.xposed.XposedBridge;
import java.util.List;
import kotlin.Metadata;
import kotlin.jvm.internal.DefaultConstructorMarker;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: SkipUsersHook.kt */
@Metadata(d1 = {"\u0000F\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010 \n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\t\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\u0018\u00002\u00020\u0001:\u0001\u0016B%\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\f\u0010\u0004\u001a\b\u0012\u0004\u0012\u00020\u00060\u0005\u0012\b\b\u0002\u0010\u0007\u001a\u00020\b¢\u0006\u0002\u0010\tJ\b\u0010\n\u001a\u00020\u000bH\u0016J\u0010\u0010\f\u001a\u00020\r2\u0006\u0010\u000e\u001a\u00020\u000bH\u0016J\u0010\u0010\u000f\u001a\u00020\u00102\u0006\u0010\u000e\u001a\u00020\u000bH\u0016J$\u0010\u0011\u001a\u00020\u00122\u0006\u0010\u000e\u001a\u00020\u000b2\b\u0010\u0013\u001a\u0004\u0018\u00010\u00122\b\u0010\u0014\u001a\u0004\u0018\u00010\u0015H\u0016R\u000e\u0010\u0002\u001a\u00020\u0003X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\bX\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\u0004\u001a\b\u0012\u0004\u0012\u00020\u00060\u0005X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0017"}, d2 = {"Lcom/bood/hook/UserSkipAdapter;", "Landroid/widget/BaseAdapter;", "context", "Landroid/content/Context;", "userList", "", "Lcom/bood/hook/SkipUsersHook$SkipUserEntry;", "dark", "", "(Landroid/content/Context;Ljava/util/List;Z)V", "getCount", "", "getItem", "", "position", "getItemId", "", "getView", "Landroid/view/View;", "convertView", "parent", "Landroid/view/ViewGroup;", "ViewHolder", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class UserSkipAdapter extends BaseAdapter {
    private final Context context;
    private final boolean dark;
    private final List<SkipUsersHook.SkipUserEntry> userList;

    @Override // android.widget.Adapter
    public long getItemId(int position) {
        return position;
    }

    public /* synthetic */ UserSkipAdapter(Context context, List list, boolean z, int i, DefaultConstructorMarker defaultConstructorMarker) {
        this(context, list, (i & 4) != 0 ? false : z);
    }

    public UserSkipAdapter(Context context, List<SkipUsersHook.SkipUserEntry> userList, boolean z) {
        Intrinsics.checkNotNullParameter(context, "context");
        Intrinsics.checkNotNullParameter(userList, "userList");
        this.context = context;
        this.userList = userList;
        this.dark = z;
    }

    @Override // android.widget.Adapter
    public int getCount() {
        return this.userList.size();
    }

    @Override // android.widget.Adapter
    public Object getItem(int position) {
        return this.userList.get(position);
    }

    @Override // android.widget.Adapter
    public View getView(int position, View convertView, ViewGroup parent) {
        ViewHolder viewHolder;
        if (convertView == null) {
            LinearLayout linearLayout = new LinearLayout(this.context);
            linearLayout.setOrientation(0);
            linearLayout.setPadding(30, 20, 30, 20);
            convertView = linearLayout;
            ImageView imageView = new ImageView(this.context);
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(100, 100);
            layoutParams.setMarginEnd(30);
            imageView.setLayoutParams(layoutParams);
            imageView.setScaleType(ImageView.ScaleType.CENTER_CROP);
            GradientDrawable gradientDrawable = new GradientDrawable();
            gradientDrawable.setColor(Color.parseColor("#333333"));
            gradientDrawable.setCornerRadius(50.0f);
            imageView.setBackground(gradientDrawable);
            LinearLayout linearLayout2 = new LinearLayout(this.context);
            linearLayout2.setOrientation(1);
            linearLayout2.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
            TextView textView = new TextView(this.context);
            textView.setTextSize(16.0f);
            textView.setTextColor(Color.parseColor(this.dark ? "#E0E0E0" : "#222222"));
            TextView textView2 = new TextView(this.context);
            textView2.setTextSize(12.0f);
            textView2.setTextColor(Color.parseColor(this.dark ? "#AAAAAA" : "#666666"));
            linearLayout2.addView(textView);
            linearLayout2.addView(textView2);
            LinearLayout linearLayout3 = convertView;
            linearLayout3.addView(imageView);
            linearLayout3.addView(linearLayout2);
            viewHolder = new ViewHolder(imageView, textView, textView2);
            linearLayout3.setTag(viewHolder);
        } else {
            Object tag = convertView.getTag();
            Intrinsics.checkNotNull(tag, "null cannot be cast to non-null type com.bood.hook.UserSkipAdapter.ViewHolder");
            viewHolder = (ViewHolder) tag;
        }
        SkipUsersHook.SkipUserEntry skipUserEntry = this.userList.get(position);
        viewHolder.getNameView().setText(skipUserEntry.getNickname().length() > 0 ? skipUserEntry.getNickname() : "用户 " + skipUserEntry.getInternalUid());
        viewHolder.getIdView().setText("ID: " + skipUserEntry.getInternalUid());
        if (skipUserEntry.getAvatarUrl().length() > 0) {
            try {
                Glide.with(this.context).load(skipUserEntry.getAvatarUrl()).circleCrop().placeholder(viewHolder.getAvatarView().getBackground()).into(viewHolder.getAvatarView());
            } catch (Throwable th) {
                XposedBridge.log("UserSkipAdapter: 加载头像失败 " + th.getMessage());
            }
        }
        return convertView;
    }

    /* compiled from: SkipUsersHook.kt */
    @Metadata(d1 = {"\u0000,\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\f\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u000e\n\u0000\b\u0086\b\u0018\u00002\u00020\u0001B\u001d\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0005¢\u0006\u0002\u0010\u0007J\t\u0010\r\u001a\u00020\u0003HÆ\u0003J\t\u0010\u000e\u001a\u00020\u0005HÆ\u0003J\t\u0010\u000f\u001a\u00020\u0005HÆ\u0003J'\u0010\u0010\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u0005HÆ\u0001J\u0013\u0010\u0011\u001a\u00020\u00122\b\u0010\u0013\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0014\u001a\u00020\u0015HÖ\u0001J\t\u0010\u0016\u001a\u00020\u0017HÖ\u0001R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\b\u0010\tR\u0011\u0010\u0006\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\u000bR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\u000b¨\u0006\u0018"}, d2 = {"Lcom/bood/hook/UserSkipAdapter$ViewHolder;", "", "avatarView", "Landroid/widget/ImageView;", "nameView", "Landroid/widget/TextView;", "idView", "(Landroid/widget/ImageView;Landroid/widget/TextView;Landroid/widget/TextView;)V", "getAvatarView", "()Landroid/widget/ImageView;", "getIdView", "()Landroid/widget/TextView;", "getNameView", "component1", "component2", "component3", "copy", "equals", "", "other", "hashCode", "", "toString", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class ViewHolder {
        private final ImageView avatarView;
        private final TextView idView;
        private final TextView nameView;

        public static /* synthetic */ ViewHolder copy$default(ViewHolder viewHolder, ImageView imageView, TextView textView, TextView textView2, int i, Object obj) {
            if ((i & 1) != 0) {
                imageView = viewHolder.avatarView;
            }
            if ((i & 2) != 0) {
                textView = viewHolder.nameView;
            }
            if ((i & 4) != 0) {
                textView2 = viewHolder.idView;
            }
            return viewHolder.copy(imageView, textView, textView2);
        }

        /* renamed from: component1, reason: from getter */
        public final ImageView getAvatarView() {
            return this.avatarView;
        }

        /* renamed from: component2, reason: from getter */
        public final TextView getNameView() {
            return this.nameView;
        }

        /* renamed from: component3, reason: from getter */
        public final TextView getIdView() {
            return this.idView;
        }

        public final ViewHolder copy(ImageView avatarView, TextView nameView, TextView idView) {
            Intrinsics.checkNotNullParameter(avatarView, "avatarView");
            Intrinsics.checkNotNullParameter(nameView, "nameView");
            Intrinsics.checkNotNullParameter(idView, "idView");
            return new ViewHolder(avatarView, nameView, idView);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof ViewHolder)) {
                return false;
            }
            ViewHolder viewHolder = (ViewHolder) other;
            return Intrinsics.areEqual(this.avatarView, viewHolder.avatarView) && Intrinsics.areEqual(this.nameView, viewHolder.nameView) && Intrinsics.areEqual(this.idView, viewHolder.idView);
        }

        public int hashCode() {
            return (((this.avatarView.hashCode() * 31) + this.nameView.hashCode()) * 31) + this.idView.hashCode();
        }

        public String toString() {
            return "ViewHolder(avatarView=" + this.avatarView + ", nameView=" + this.nameView + ", idView=" + this.idView + ")";
        }

        public ViewHolder(ImageView avatarView, TextView nameView, TextView idView) {
            Intrinsics.checkNotNullParameter(avatarView, "avatarView");
            Intrinsics.checkNotNullParameter(nameView, "nameView");
            Intrinsics.checkNotNullParameter(idView, "idView");
            this.avatarView = avatarView;
            this.nameView = nameView;
            this.idView = idView;
        }

        public final ImageView getAvatarView() {
            return this.avatarView;
        }

        public final TextView getNameView() {
            return this.nameView;
        }

        public final TextView getIdView() {
            return this.idView;
        }
    }
}
