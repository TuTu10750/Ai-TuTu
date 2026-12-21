package com.bood.hook;

import android.app.AndroidAppHelper;
import android.content.ContentResolver;
import android.content.ContentUris;
import android.content.ContentValues;
import android.content.Context;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XposedBridge;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.List;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.io.ByteStreamsKt;
import kotlin.io.CloseableKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: ChatBackupHelper.kt */
@Metadata(d1 = {"\u0000\\\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0010 \n\u0002\b\u0006\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\b\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\nJ\u0010\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u0004H\u0002J*\u0010\u000e\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u000f\u001a\u00020\u00102\u0006\u0010\u0011\u001a\u00020\u00042\u0006\u0010\u0012\u001a\u00020\u0004H\u0002J(\u0010\u0013\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u00162\u0006\u0010\u0017\u001a\u00020\u00162\u0006\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u0019\u001a\u00020\u0004H\u0002J\u001a\u0010\u001a\u001a\u0004\u0018\u00010\u00042\u0006\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002J\u0010\u0010\u001d\u001a\u00020\u001e2\u0006\u0010\u001f\u001a\u00020 H\u0002J\u001a\u0010!\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u0012\u001a\u00020\u0004H\u0002J\u001a\u0010\"\u001a\u0004\u0018\u00010\u00102\u0006\u0010#\u001a\u00020$2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002J\u001a\u0010%\u001a\u0004\u0018\u00010\u00042\u0006\u0010&\u001a\u00020\u00162\u0006\u0010\u0018\u001a\u00020\u0004H\u0002J\n\u0010'\u001a\u0004\u0018\u00010\u0004H\u0002J\u0010\u0010(\u001a\u00020\u00042\u0006\u0010\t\u001a\u00020\nH\u0002J\n\u0010)\u001a\u0004\u0018\u00010\u0004H\u0002J\u0014\u0010*\u001a\b\u0012\u0004\u0012\u00020\u00040+2\u0006\u0010\t\u001a\u00020\nJ\u001c\u0010,\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\n2\n\b\u0002\u0010-\u001a\u0004\u0018\u00010\u0004J\u001a\u0010.\u001a\u0004\u0018\u00010\u00042\u0006\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002J\"\u0010/\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002J\"\u00100\u001a\u0004\u0018\u00010\u00042\u0006\u0010\t\u001a\u00020\n2\u0006\u0010\u001b\u001a\u00020\u001c2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u00061"}, d2 = {"Lcom/bood/hook/ChatBackupHelper;", "", "()V", "SOURCE_DB_NAME", "", "TABLE_CHATTING", "TABLE_SESSION", "TAG", "backup", "context", "Landroid/content/Context;", "callHostRestore", "", "filePath", "copyFromMediaStoreToHostDir", "contentUri", "Landroid/net/Uri;", "fileName", "uid", "copyTable", "", "srcDb", "Landroid/database/sqlite/SQLiteDatabase;", "dstDb", "tableName", "loadName", "copyToHostDir", "srcFile", "Ljava/io/File;", "cursorToContentValues", "Landroid/content/ContentValues;", "cursor", "Landroid/database/Cursor;", "findBackupFile", "findExistingMediaStoreFile", "resolver", "Landroid/content/ContentResolver;", "getCreateTableSql", "db", "getCurrentUid", "getSrcDbPath", "getUidFromPrefs", "listBackups", "", "restore", "backupFilePath", "saveToDownloadsLegacy", "saveToDownloadsMediaStore", "saveToHostExternalDir", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ChatBackupHelper {
    public static final ChatBackupHelper INSTANCE = new ChatBackupHelper();
    private static final String SOURCE_DB_NAME = "blued2015.db";
    private static final String TABLE_CHATTING = "ChattingModel";
    private static final String TABLE_SESSION = "SessionModel";
    private static final String TAG = "llhook-ChatBackup";

    private ChatBackupHelper() {
    }

    /* JADX WARN: Removed duplicated region for block: B:15:0x0042 A[Catch: all -> 0x00d4, TryCatch #0 {all -> 0x00d4, blocks: (B:3:0x000c, B:5:0x001b, B:8:0x002c, B:10:0x0036, B:15:0x0042, B:17:0x0048, B:19:0x0064, B:20:0x0067, B:26:0x009a, B:28:0x00a7, B:29:0x00b0, B:31:0x00b5, B:34:0x00ac, B:40:0x00d0, B:41:0x00d3, B:22:0x006b, B:25:0x0097, B:37:0x00cb, B:38:0x00ce), top: B:2:0x000c, inners: #2 }] */
    /* JADX WARN: Removed duplicated region for block: B:17:0x0048 A[Catch: all -> 0x00d4, TryCatch #0 {all -> 0x00d4, blocks: (B:3:0x000c, B:5:0x001b, B:8:0x002c, B:10:0x0036, B:15:0x0042, B:17:0x0048, B:19:0x0064, B:20:0x0067, B:26:0x009a, B:28:0x00a7, B:29:0x00b0, B:31:0x00b5, B:34:0x00ac, B:40:0x00d0, B:41:0x00d3, B:22:0x006b, B:25:0x0097, B:37:0x00cb, B:38:0x00ce), top: B:2:0x000c, inners: #2 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.String backup(android.content.Context r9) {
        /*
            r8 = this;
            java.lang.String r0 = "llhook-ChatBackup: 临时文件创建成功: "
            java.lang.String r1 = "android_"
            java.lang.String r2 = "llhook-ChatBackup: 源数据库不存在: "
            java.lang.String r3 = "context"
            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r9, r3)
            r3 = 0
            java.lang.String r4 = r8.getSrcDbPath(r9)     // Catch: java.lang.Throwable -> Ld4
            java.io.File r5 = new java.io.File     // Catch: java.lang.Throwable -> Ld4
            r5.<init>(r4)     // Catch: java.lang.Throwable -> Ld4
            boolean r5 = r5.exists()     // Catch: java.lang.Throwable -> Ld4
            if (r5 != 0) goto L2c
            java.lang.StringBuilder r9 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> Ld4
            r9.<init>(r2)     // Catch: java.lang.Throwable -> Ld4
            java.lang.StringBuilder r9 = r9.append(r4)     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r9 = r9.toString()     // Catch: java.lang.Throwable -> Ld4
            de.robv.android.xposed.XposedBridge.log(r9)     // Catch: java.lang.Throwable -> Ld4
            return r3
        L2c:
            java.lang.String r2 = r8.getCurrentUid()     // Catch: java.lang.Throwable -> Ld4
            r5 = r2
            java.lang.CharSequence r5 = (java.lang.CharSequence) r5     // Catch: java.lang.Throwable -> Ld4
            r6 = 1
            if (r5 == 0) goto L3f
            int r5 = r5.length()     // Catch: java.lang.Throwable -> Ld4
            if (r5 != 0) goto L3d
            goto L3f
        L3d:
            r5 = 0
            goto L40
        L3f:
            r5 = r6
        L40:
            if (r5 == 0) goto L48
            java.lang.String r9 = "llhook-ChatBackup: 无法获取当前用户 UID"
            de.robv.android.xposed.XposedBridge.log(r9)     // Catch: java.lang.Throwable -> Ld4
            return r3
        L48:
            java.lang.StringBuilder r5 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> Ld4
            r5.<init>(r1)     // Catch: java.lang.Throwable -> Ld4
            java.lang.StringBuilder r1 = r5.append(r2)     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r1 = r1.toString()     // Catch: java.lang.Throwable -> Ld4
            java.io.File r5 = new java.io.File     // Catch: java.lang.Throwable -> Ld4
            java.io.File r7 = r9.getCacheDir()     // Catch: java.lang.Throwable -> Ld4
            r5.<init>(r7, r1)     // Catch: java.lang.Throwable -> Ld4
            boolean r7 = r5.exists()     // Catch: java.lang.Throwable -> Ld4
            if (r7 == 0) goto L67
            r5.delete()     // Catch: java.lang.Throwable -> Ld4
        L67:
            android.database.sqlite.SQLiteDatabase r4 = android.database.sqlite.SQLiteDatabase.openDatabase(r4, r3, r6)     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r6 = r5.getAbsolutePath()     // Catch: java.lang.Throwable -> Lcf
            android.database.sqlite.SQLiteDatabase r6 = android.database.sqlite.SQLiteDatabase.openOrCreateDatabase(r6, r3)     // Catch: java.lang.Throwable -> Lcf
            kotlin.jvm.internal.Intrinsics.checkNotNull(r4)     // Catch: java.lang.Throwable -> Lca
            kotlin.jvm.internal.Intrinsics.checkNotNull(r6)     // Catch: java.lang.Throwable -> Lca
            java.lang.String r7 = "SessionModel"
            r8.copyTable(r4, r6, r7, r2)     // Catch: java.lang.Throwable -> Lca
            java.lang.String r7 = "ChattingModel"
            r8.copyTable(r4, r6, r7, r2)     // Catch: java.lang.Throwable -> Lca
            java.lang.String r2 = r5.getAbsolutePath()     // Catch: java.lang.Throwable -> Lca
            java.lang.StringBuilder r7 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> Lca
            r7.<init>(r0)     // Catch: java.lang.Throwable -> Lca
            java.lang.StringBuilder r0 = r7.append(r2)     // Catch: java.lang.Throwable -> Lca
            java.lang.String r0 = r0.toString()     // Catch: java.lang.Throwable -> Lca
            de.robv.android.xposed.XposedBridge.log(r0)     // Catch: java.lang.Throwable -> Lca
            r6.close()     // Catch: java.lang.Throwable -> Lcf
            r4.close()     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r0 = r8.saveToHostExternalDir(r9, r5, r1)     // Catch: java.lang.Throwable -> Ld4
            int r2 = android.os.Build.VERSION.SDK_INT     // Catch: java.lang.Throwable -> Ld4
            r4 = 29
            if (r2 < r4) goto Lac
            java.lang.String r9 = r8.saveToDownloadsMediaStore(r9, r5, r1)     // Catch: java.lang.Throwable -> Ld4
            goto Lb0
        Lac:
            java.lang.String r9 = r8.saveToDownloadsLegacy(r5, r1)     // Catch: java.lang.Throwable -> Ld4
        Lb0:
            r5.delete()     // Catch: java.lang.Throwable -> Ld4
            if (r9 == 0) goto Lc9
            java.lang.StringBuilder r0 = new java.lang.StringBuilder     // Catch: java.lang.Throwable -> Ld4
            r0.<init>()     // Catch: java.lang.Throwable -> Ld4
            java.lang.StringBuilder r9 = r0.append(r9)     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r0 = "（宿主可直接从本地恢复）"
            java.lang.StringBuilder r9 = r9.append(r0)     // Catch: java.lang.Throwable -> Ld4
            java.lang.String r0 = r9.toString()     // Catch: java.lang.Throwable -> Ld4
        Lc9:
            return r0
        Lca:
            r9 = move-exception
            r6.close()     // Catch: java.lang.Throwable -> Lcf
            throw r9     // Catch: java.lang.Throwable -> Lcf
        Lcf:
            r9 = move-exception
            r4.close()     // Catch: java.lang.Throwable -> Ld4
            throw r9     // Catch: java.lang.Throwable -> Ld4
        Ld4:
            r9 = move-exception
            java.lang.String r0 = r9.getMessage()
            java.lang.StringBuilder r1 = new java.lang.StringBuilder
            java.lang.String r2 = "llhook-ChatBackup: 备份失败: "
            r1.<init>(r2)
            java.lang.StringBuilder r0 = r1.append(r0)
            java.lang.String r0 = r0.toString()
            de.robv.android.xposed.XposedBridge.log(r0)
            r9.printStackTrace()
            return r3
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatBackupHelper.backup(android.content.Context):java.lang.String");
    }

    private final String saveToDownloadsMediaStore(Context context, File srcFile, String fileName) {
        Uri uri;
        ContentResolver contentResolver = context.getContentResolver();
        Intrinsics.checkNotNull(contentResolver);
        Uri findExistingMediaStoreFile = findExistingMediaStoreFile(contentResolver, fileName);
        if (findExistingMediaStoreFile != null) {
            XposedBridge.log("llhook-ChatBackup: 发现已存在的备份文件，准备覆盖: " + fileName);
            contentResolver.delete(findExistingMediaStoreFile, null, null);
        }
        ContentValues contentValues = new ContentValues();
        contentValues.put("_display_name", fileName);
        contentValues.put("mime_type", "application/octet-stream");
        contentValues.put("relative_path", Environment.DIRECTORY_DOWNLOADS);
        try {
            uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, contentValues);
            if (uri == null) {
                return null;
            }
            try {
                OutputStream openOutputStream = contentResolver.openOutputStream(uri);
                if (openOutputStream != null) {
                    FileInputStream fileInputStream = openOutputStream;
                    try {
                        OutputStream outputStream = fileInputStream;
                        fileInputStream = new FileInputStream(srcFile);
                        try {
                            long copyTo$default = ByteStreamsKt.copyTo$default(fileInputStream, outputStream, 0, 2, null);
                            CloseableKt.closeFinally(fileInputStream, null);
                            Long.valueOf(copyTo$default);
                            CloseableKt.closeFinally(fileInputStream, null);
                        } finally {
                        }
                    } finally {
                    }
                }
                XposedBridge.log("llhook-ChatBackup: MediaStore 保存成功: " + fileName);
                return Environment.DIRECTORY_DOWNLOADS + "/" + fileName;
            } catch (Throwable th) {
                th = th;
                if (uri != null) {
                    contentResolver.delete(uri, null, null);
                }
                throw th;
            }
        } catch (Throwable th2) {
            th = th2;
            uri = null;
        }
    }

    private final Uri findExistingMediaStoreFile(ContentResolver resolver, String fileName) {
        Uri EXTERNAL_CONTENT_URI = MediaStore.Downloads.EXTERNAL_CONTENT_URI;
        Intrinsics.checkNotNullExpressionValue(EXTERNAL_CONTENT_URI, "EXTERNAL_CONTENT_URI");
        Cursor query = resolver.query(EXTERNAL_CONTENT_URI, new String[]{"_id"}, "_display_name = ?", new String[]{fileName}, null);
        if (query == null) {
            return null;
        }
        Cursor cursor = query;
        try {
            Cursor cursor2 = cursor;
            Uri withAppendedId = cursor2.moveToFirst() ? ContentUris.withAppendedId(EXTERNAL_CONTENT_URI, cursor2.getLong(cursor2.getColumnIndexOrThrow("_id"))) : null;
            CloseableKt.closeFinally(cursor, null);
            return withAppendedId;
        } catch (Throwable th) {
            try {
                throw th;
            } catch (Throwable th2) {
                CloseableKt.closeFinally(cursor, th);
                throw th2;
            }
        }
    }

    private final String saveToDownloadsLegacy(File srcFile, String fileName) {
        File externalStoragePublicDirectory = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
        if (!externalStoragePublicDirectory.exists()) {
            externalStoragePublicDirectory.mkdirs();
        }
        File file = new File(externalStoragePublicDirectory, fileName);
        FileOutputStream fileInputStream = new FileInputStream(srcFile);
        try {
            FileInputStream fileInputStream2 = fileInputStream;
            fileInputStream = new FileOutputStream(file);
            try {
                ByteStreamsKt.copyTo$default(fileInputStream2, fileInputStream, 0, 2, null);
                CloseableKt.closeFinally(fileInputStream, null);
                CloseableKt.closeFinally(fileInputStream, null);
                XposedBridge.log("llhook-ChatBackup: Legacy 保存成功: " + file.getAbsolutePath());
                return file.getAbsolutePath();
            } finally {
            }
        } finally {
        }
    }

    private final String saveToHostExternalDir(Context context, File srcFile, String fileName) {
        try {
            File file = new File("/storage/emulated/0/Android/data/" + Config.INSTANCE.getCurrentTargetPackage() + "/files/blued");
            if (!file.exists()) {
                file.mkdirs();
            }
            File file2 = new File(file, fileName);
            FileOutputStream fileInputStream = new FileInputStream(srcFile);
            try {
                FileInputStream fileInputStream2 = fileInputStream;
                fileInputStream = new FileOutputStream(file2);
                try {
                    ByteStreamsKt.copyTo$default(fileInputStream2, fileInputStream, 0, 2, null);
                    CloseableKt.closeFinally(fileInputStream, null);
                    CloseableKt.closeFinally(fileInputStream, null);
                    XposedBridge.log("llhook-ChatBackup: 宿主外部目录保存成功: " + file2.getAbsolutePath());
                    return file2.getAbsolutePath();
                } finally {
                }
            } finally {
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 宿主外部目录保存失败: " + th.getMessage());
            return null;
        }
    }

    private final String getSrcDbPath(Context context) {
        String absolutePath = context.getDatabasePath(SOURCE_DB_NAME).getAbsolutePath();
        Intrinsics.checkNotNullExpressionValue(absolutePath, "getAbsolutePath(...)");
        return absolutePath;
    }

    private final String getCurrentUid() {
        Class<?> cls;
        try {
            Class<?> loadClass = AndroidAppHelper.currentApplication().getClassLoader().loadClass(Config.TargetClasses.USER_INFO);
            Object invoke = loadClass.getDeclaredMethod("getLoginUserInfo", new Class[0]).invoke(loadClass.getDeclaredMethod("getInstance", new Class[0]).invoke(null, new Object[0]), new Object[0]);
            Field declaredField = (invoke == null || (cls = invoke.getClass()) == null) ? null : cls.getDeclaredField("uid");
            if (declaredField != null) {
                declaredField.setAccessible(true);
            }
            Object obj = declaredField != null ? declaredField.get(invoke) : null;
            if (obj instanceof Long) {
                if (((Number) obj).longValue() > 0) {
                    return String.valueOf(((Number) obj).longValue());
                }
                return null;
            }
            if (!(obj instanceof String)) {
                return null;
            }
            if (((CharSequence) obj).length() > 0) {
                return (String) obj;
            }
            return null;
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 获取 UID 失败: " + th.getMessage());
            return getUidFromPrefs();
        }
    }

    private final String getUidFromPrefs() {
        try {
            SharedPreferences sharedPreferences = AndroidAppHelper.currentApplication().getSharedPreferences("user_info", 0);
            String string = sharedPreferences.getString("uid", "");
            if (string == null) {
                string = String.valueOf(sharedPreferences.getLong("uid", 0L));
            }
            Intrinsics.checkNotNull(string);
            if (!(string.length() > 0)) {
                return null;
            }
            if (Intrinsics.areEqual(string, "0")) {
                return null;
            }
            return string;
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 从 Prefs 获取 UID 失败: " + th.getMessage());
            return null;
        }
    }

    private final void copyTable(SQLiteDatabase srcDb, SQLiteDatabase dstDb, String tableName, String loadName) {
        String createTableSql = getCreateTableSql(srcDb, tableName);
        if (createTableSql == null) {
            XposedBridge.log("llhook-ChatBackup: 表 " + tableName + " 不存在，跳过");
            return;
        }
        dstDb.execSQL(StringsKt.replace(createTableSql, "CREATE TABLE", "CREATE TABLE IF NOT EXISTS", true));
        Cursor rawQuery = srcDb.rawQuery("SELECT * FROM " + tableName + " WHERE loadName = ?", new String[]{loadName});
        try {
            if (rawQuery.getCount() == 0) {
                XposedBridge.log("llhook-ChatBackup: 表 " + tableName + " 无数据 (loadName=" + loadName + ")");
                return;
            }
            dstDb.beginTransaction();
            try {
                rawQuery.moveToFirst();
                int i = 0;
                while (!rawQuery.isAfterLast()) {
                    Intrinsics.checkNotNull(rawQuery);
                    dstDb.insert(tableName, null, cursorToContentValues(rawQuery));
                    i++;
                    rawQuery.moveToNext();
                }
                dstDb.setTransactionSuccessful();
                XposedBridge.log("llhook-ChatBackup: 表 " + tableName + " 复制了 " + i + " 条记录");
            } finally {
                dstDb.endTransaction();
            }
        } finally {
            rawQuery.close();
        }
    }

    private final String getCreateTableSql(SQLiteDatabase db, String tableName) {
        Cursor rawQuery = db.rawQuery("SELECT sql FROM sqlite_master WHERE type='table' AND name=?", new String[]{tableName});
        try {
            return rawQuery.moveToFirst() ? rawQuery.getString(0) : null;
        } finally {
            rawQuery.close();
        }
    }

    public static /* synthetic */ String restore$default(ChatBackupHelper chatBackupHelper, Context context, String str, int i, Object obj) {
        if ((i & 2) != 0) {
            str = null;
        }
        return chatBackupHelper.restore(context, str);
    }

    /* JADX WARN: Removed duplicated region for block: B:10:0x002b A[Catch: all -> 0x010a, TryCatch #0 {all -> 0x010a, blocks: (B:3:0x0014, B:5:0x001f, B:10:0x002b, B:14:0x0033, B:16:0x003c, B:18:0x0042, B:20:0x004d, B:22:0x005e, B:24:0x007f, B:26:0x0097, B:28:0x00a3, B:30:0x00bf, B:32:0x00c9, B:34:0x00e8, B:36:0x00fe, B:38:0x0104), top: B:2:0x0014 }] */
    /* JADX WARN: Removed duplicated region for block: B:13:0x0031  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.String restore(android.content.Context r19, java.lang.String r20) {
        /*
            Method dump skipped, instructions count: 293
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatBackupHelper.restore(android.content.Context, java.lang.String):java.lang.String");
    }

    private final boolean callHostRestore(String filePath) {
        try {
            ClassLoader classLoader = AndroidAppHelper.currentApplication().getClassLoader();
            Class<?> loadClass = classLoader.loadClass("com.blued.android.chat.grpc.backup.MsgBackupManager");
            Object invoke = loadClass.getDeclaredMethod("getInstance", new Class[0]).invoke(null, new Object[0]);
            Class<?> loadClass2 = classLoader.loadClass("com.blued.android.chat.grpc.backup.MsgBackupManager$ReserveListener");
            loadClass.getDeclaredMethod("restoreMsgDb", String.class, loadClass2).invoke(invoke, filePath, Proxy.newProxyInstance(classLoader, new Class[]{loadClass2}, new InvocationHandler() { // from class: com.bood.hook.ChatBackupHelper$$ExternalSyntheticLambda0
                @Override // java.lang.reflect.InvocationHandler
                public final Object invoke(Object obj, Method method, Object[] objArr) {
                    Object callHostRestore$lambda$9;
                    callHostRestore$lambda$9 = ChatBackupHelper.callHostRestore$lambda$9(obj, method, objArr);
                    return callHostRestore$lambda$9;
                }
            }));
            return true;
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 反射调用宿主 restoreMsgDb 失败: " + th.getMessage());
            th.printStackTrace();
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Can't fix incorrect switch cases order, some code will duplicate */
    /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue */
    public static final Object callHostRestore$lambda$9(Object obj, Method method, Object[] objArr) {
        String name = method.getName();
        if (name != null) {
            switch (name.hashCode()) {
                case -1413001325:
                    if (name.equals("onRestoreSucceed")) {
                        XposedBridge.log("llhook-ChatBackup: [宿主回调] 还原成功!");
                        break;
                    }
                    break;
                case -1349867671:
                    if (name.equals("onError")) {
                        Object obj2 = objArr != null ? objArr[0] : null;
                        String str = obj2 instanceof String ? (String) obj2 : null;
                        if (str == null) {
                            str = "未知错误";
                        }
                        XposedBridge.log("llhook-ChatBackup: [宿主回调] 错误: " + str);
                        break;
                    }
                    break;
                case -1336895037:
                    if (name.equals("onStart")) {
                        XposedBridge.log("llhook-ChatBackup: [宿主回调] 还原开始");
                        break;
                    }
                    break;
                case 542041509:
                    if (name.equals("onReserveSucceed")) {
                        XposedBridge.log("llhook-ChatBackup: [宿主回调] 备份成功: " + (objArr != null ? objArr[0] : null));
                        break;
                    }
                    break;
            }
        }
        return null;
    }

    private final String findBackupFile(Context context, String uid) {
        String str = "android_" + uid;
        String str2 = "/storage/emulated/0/Android/data/" + Config.INSTANCE.getCurrentTargetPackage() + "/files/blued/" + str;
        if (new File(str2).exists()) {
            XposedBridge.log("llhook-ChatBackup: 在宿主外部目录找到备份: " + str2);
            return str2;
        }
        if (Build.VERSION.SDK_INT >= 29) {
            ContentResolver contentResolver = context.getContentResolver();
            Uri EXTERNAL_CONTENT_URI = MediaStore.Downloads.EXTERNAL_CONTENT_URI;
            Intrinsics.checkNotNullExpressionValue(EXTERNAL_CONTENT_URI, "EXTERNAL_CONTENT_URI");
            Cursor query = contentResolver.query(EXTERNAL_CONTENT_URI, new String[]{"_id", "_display_name"}, "_display_name = ?", new String[]{str}, null);
            if (query != null) {
                Cursor cursor = query;
                try {
                    Cursor cursor2 = cursor;
                    if (cursor2.moveToFirst()) {
                        Uri withAppendedId = ContentUris.withAppendedId(EXTERNAL_CONTENT_URI, cursor2.getLong(cursor2.getColumnIndexOrThrow("_id")));
                        Intrinsics.checkNotNullExpressionValue(withAppendedId, "withAppendedId(...)");
                        XposedBridge.log("llhook-ChatBackup: 在下载目录(MediaStore)找到备份: " + str);
                        String copyFromMediaStoreToHostDir = INSTANCE.copyFromMediaStoreToHostDir(context, withAppendedId, str, uid);
                        CloseableKt.closeFinally(cursor, null);
                        return copyFromMediaStoreToHostDir;
                    }
                    Unit unit = Unit.INSTANCE;
                    CloseableKt.closeFinally(cursor, null);
                } finally {
                }
            }
        } else {
            File file = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), str);
            if (file.exists()) {
                XposedBridge.log("llhook-ChatBackup: 在下载目录找到备份: " + file.getAbsolutePath());
                return copyToHostDir(file, str);
            }
        }
        XposedBridge.log("llhook-ChatBackup: 未找到备份文件 " + str);
        return null;
    }

    private final String copyFromMediaStoreToHostDir(Context context, Uri contentUri, String fileName, String uid) {
        try {
            File file = new File("/storage/emulated/0/Android/data/" + Config.INSTANCE.getCurrentTargetPackage() + "/files/blued");
            if (!file.exists()) {
                file.mkdirs();
            }
            File file2 = new File(file, fileName);
            InputStream openInputStream = context.getContentResolver().openInputStream(contentUri);
            if (openInputStream != null) {
                FileOutputStream fileOutputStream = openInputStream;
                try {
                    InputStream inputStream = fileOutputStream;
                    fileOutputStream = new FileOutputStream(file2);
                    try {
                        long copyTo$default = ByteStreamsKt.copyTo$default(inputStream, fileOutputStream, 0, 2, null);
                        CloseableKt.closeFinally(fileOutputStream, null);
                        Long.valueOf(copyTo$default);
                        CloseableKt.closeFinally(fileOutputStream, null);
                    } finally {
                    }
                } finally {
                }
            }
            XposedBridge.log("llhook-ChatBackup: 已拷贝到宿主目录: " + file2.getAbsolutePath());
            return file2.getAbsolutePath();
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 拷贝失败: " + th.getMessage());
            return null;
        }
    }

    private final String copyToHostDir(File srcFile, String fileName) {
        try {
            File file = new File("/storage/emulated/0/Android/data/" + Config.INSTANCE.getCurrentTargetPackage() + "/files/blued");
            if (!file.exists()) {
                file.mkdirs();
            }
            File file2 = new File(file, fileName);
            FileOutputStream fileInputStream = new FileInputStream(srcFile);
            try {
                FileInputStream fileInputStream2 = fileInputStream;
                fileInputStream = new FileOutputStream(file2);
                try {
                    ByteStreamsKt.copyTo$default(fileInputStream2, fileInputStream, 0, 2, null);
                    CloseableKt.closeFinally(fileInputStream, null);
                    CloseableKt.closeFinally(fileInputStream, null);
                    XposedBridge.log("llhook-ChatBackup: 已拷贝到宿主目录: " + file2.getAbsolutePath());
                    return file2.getAbsolutePath();
                } finally {
                }
            } finally {
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 拷贝失败: " + th.getMessage());
            return null;
        }
    }

    public final List<String> listBackups(Context context) {
        File[] listFiles;
        File[] listFiles2;
        Intrinsics.checkNotNullParameter(context, "context");
        ArrayList arrayList = new ArrayList();
        try {
            File file = new File("/storage/emulated/0/Android/data/" + Config.INSTANCE.getCurrentTargetPackage() + "/files/blued");
            if (file.exists() && (listFiles2 = file.listFiles()) != null) {
                for (File file2 : listFiles2) {
                    String name = file2.getName();
                    Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
                    if (StringsKt.startsWith$default(name, "android_", false, 2, (Object) null)) {
                        String absolutePath = file2.getAbsolutePath();
                        Intrinsics.checkNotNullExpressionValue(absolutePath, "getAbsolutePath(...)");
                        arrayList.add(absolutePath);
                    }
                }
            }
            if (Build.VERSION.SDK_INT >= 29) {
                ContentResolver contentResolver = context.getContentResolver();
                Uri EXTERNAL_CONTENT_URI = MediaStore.Downloads.EXTERNAL_CONTENT_URI;
                Intrinsics.checkNotNullExpressionValue(EXTERNAL_CONTENT_URI, "EXTERNAL_CONTENT_URI");
                Cursor query = contentResolver.query(EXTERNAL_CONTENT_URI, new String[]{"_id", "_display_name"}, "_display_name LIKE ?", new String[]{"android_%"}, null);
                if (query != null) {
                    Cursor cursor = query;
                    try {
                        Cursor cursor2 = cursor;
                        while (cursor2.moveToNext()) {
                            String string = cursor2.getString(cursor2.getColumnIndexOrThrow("_display_name"));
                            Intrinsics.checkNotNull(string);
                            if (StringsKt.startsWith$default(string, "android_", false, 2, (Object) null)) {
                                Intrinsics.checkNotNullExpressionValue(ContentUris.withAppendedId(EXTERNAL_CONTENT_URI, cursor2.getLong(cursor2.getColumnIndexOrThrow("_id"))), "withAppendedId(...)");
                                arrayList.add("downloads:" + string);
                            }
                        }
                        Unit unit = Unit.INSTANCE;
                        CloseableKt.closeFinally(cursor, null);
                    } finally {
                    }
                }
            } else {
                File externalStoragePublicDirectory = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
                if (externalStoragePublicDirectory.exists() && (listFiles = externalStoragePublicDirectory.listFiles()) != null) {
                    for (File file3 : listFiles) {
                        String name2 = file3.getName();
                        Intrinsics.checkNotNullExpressionValue(name2, "getName(...)");
                        if (StringsKt.startsWith$default(name2, "android_", false, 2, (Object) null)) {
                            String absolutePath2 = file3.getAbsolutePath();
                            Intrinsics.checkNotNullExpressionValue(absolutePath2, "getAbsolutePath(...)");
                            arrayList.add(absolutePath2);
                        }
                    }
                }
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatBackup: 列举备份失败: " + th.getMessage());
        }
        return arrayList;
    }

    private final ContentValues cursorToContentValues(Cursor cursor) {
        ContentValues contentValues = new ContentValues();
        int columnCount = cursor.getColumnCount();
        for (int i = 0; i < columnCount; i++) {
            String columnName = cursor.getColumnName(i);
            int type = cursor.getType(i);
            if (type == 0) {
                contentValues.putNull(columnName);
            } else if (type == 1) {
                contentValues.put(columnName, Long.valueOf(cursor.getLong(i)));
            } else if (type == 2) {
                contentValues.put(columnName, Double.valueOf(cursor.getDouble(i)));
            } else if (type == 3) {
                contentValues.put(columnName, cursor.getString(i));
            } else if (type == 4) {
                contentValues.put(columnName, cursor.getBlob(i));
            }
        }
        return contentValues;
    }
}
