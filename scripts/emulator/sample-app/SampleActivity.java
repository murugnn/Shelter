package com.shelter.sample;

import android.app.Activity;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.os.Process;
import android.os.UserManager;
import android.view.View;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

// Saves a note and a counter, and shows which profile it is running in
public class SampleActivity extends Activity {
    private SharedPreferences mPrefs;
    private EditText mNote;
    private TextView mSaved;

    // Lets prepare-test-apps.sh fill in an example, unless there is some data already
    public static class SeedReceiver extends BroadcastReceiver {
        @Override
        public void onReceive(Context context, Intent intent) {
            SharedPreferences prefs = context.getSharedPreferences("data", 0);
            if (!prefs.getAll().isEmpty()) return;
            prefs.edit().putString("note", intent.getStringExtra("note"))
                    .putInt("counter", intent.getIntExtra("counter", 0)).commit();
        }
    }

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        mPrefs = getSharedPreferences("data", 0);
        boolean work = getSystemService(UserManager.class).isManagedProfile();

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.WHITE);
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            v.setPadding(48, insets.getSystemWindowInsetTop() + 48, 48, 48);
            return insets;
        });

        TextView title = text(root, getApplicationInfo().loadLabel(getPackageManager()).toString(), 28, Color.BLACK);
        title.setCompoundDrawablePadding(32);
        android.graphics.drawable.Drawable icon = getApplicationInfo().loadUnbadgedIcon(getPackageManager());
        icon.setBounds(0, 0, 144, 144);
        title.setCompoundDrawables(icon, null, null, null);
        TextView profile = text(root, (work ? "WORK PROFILE" : "PERSONAL PROFILE")
                + "  (user " + Process.myUid() / 100000 + ")", 20, Color.WHITE);
        profile.setBackgroundColor(work ? 0xffd84315 : 0xff2e7d32);
        profile.setPadding(32, 24, 32, 24);

        mSaved = text(root, "", 20, Color.BLACK);
        mNote = new EditText(this);
        mNote.setHint("Type something");
        root.addView(mNote);
        button(root, "Save", (v) -> mPrefs.edit().putString("note", mNote.getText().toString()).commit());
        button(root, "Counter +1", (v) -> mPrefs.edit().putInt("counter", mPrefs.getInt("counter", 0) + 1).commit());
        button(root, "Reset", (v) -> mPrefs.edit().clear().commit());
        setContentView(root);
        refresh();
    }

    private void refresh() {
        mSaved.setText(mPrefs.getAll().isEmpty() ? "No saved data"
                : "Saved note: " + mPrefs.getString("note", "-") + "\nCounter: " + mPrefs.getInt("counter", 0));
    }

    private TextView text(LinearLayout root, String text, int size, int color) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setPadding(0, 32, 0, 32);
        root.addView(view);
        return view;
    }

    private void button(LinearLayout root, String text, View.OnClickListener action) {
        Button button = new Button(this);
        button.setText(text);
        button.setOnClickListener((v) -> {
            action.onClick(v);
            refresh();
        });
        root.addView(button);
    }
}
