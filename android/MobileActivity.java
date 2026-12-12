package org.edremix.dkong;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

/** Preserve Godot's activity/input lifecycle; add scoped document selection only. */
public final class MobileActivity extends com.godot.game.GodotApp {
    private static volatile MobileActivity instance;
    private static final int PICK_ROM = 8301;
    private static final int MAX_BYTES = 2 * 1024 * 1024;
    private volatile int romState;
    private volatile String romPath = "", romError = "";

    public static MobileActivity getInstance() { return instance; }
    @Override public void onCreate(Bundle state) { instance = this; super.onCreate(state); }
    public int getRomState() { return romState; }
    public String getRomPath() { return romPath; }
    public String getRomError() { return romError; }
    public void clearRomResult() { romState = 0; }
    public void chooseRom() {
        romState = 1;
        runOnUiThread(new Runnable() { @Override public void run() {
            try {
                Intent picker = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                picker.addCategory(Intent.CATEGORY_OPENABLE);
                picker.setType("*/*");
                startActivityForResult(picker, PICK_ROM);
            } catch (Exception error) { romError = "Cannot open the system file picker."; romState = -1; }
        }});
    }
    @Override public void onActivityResult(int request, int result, Intent data) {
        if (request != PICK_ROM) { super.onActivityResult(request, result, data); return; }
        if (result != Activity.RESULT_OK || data == null || data.getData() == null) { romState = 0; return; }
        final Uri uri = data.getData();
        new Thread(new Runnable() { @Override public void run() {
            File temp = new File(getFilesDir(), "dkong-selected.tmp");
            File target = new File(getFilesDir(), "dkong-selected.zip");
            try {
                try (InputStream input = getContentResolver().openInputStream(uri);
                     FileOutputStream output = new FileOutputStream(temp)) {
                    if (input == null) throw new java.io.IOException("No document stream");
                    byte[] buffer = new byte[8192]; int read, total = 0;
                    while ((read = input.read(buffer)) != -1) {
                        total += read;
                        if (total > MAX_BYTES) throw new java.io.IOException("Archive exceeds 2 MB");
                        output.write(buffer, 0, read);
                    }
                    output.getFD().sync();
                }
                if (target.exists() && !target.delete()) throw new java.io.IOException("Cannot replace selection");
                if (!temp.renameTo(target)) throw new java.io.IOException("Cannot commit selection");
                romPath = target.getAbsolutePath(); romState = 2;
            } catch (Exception error) {
                temp.delete(); romError = "Cannot read selected ROM (maximum 2 MB). Please choose your supported ZIP again."; romState = -1;
            }
        }}, "ROM document copy").start();
    }
}
