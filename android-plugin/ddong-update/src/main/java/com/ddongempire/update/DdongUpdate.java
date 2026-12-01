package com.ddongempire.update;

import android.app.Activity;
import android.content.Intent;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.play.core.appupdate.AppUpdateInfo;
import com.google.android.play.core.appupdate.AppUpdateManager;
import com.google.android.play.core.appupdate.AppUpdateManagerFactory;
import com.google.android.play.core.appupdate.AppUpdateOptions;
import com.google.android.play.core.install.model.AppUpdateType;
import com.google.android.play.core.install.model.UpdateAvailability;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * 똥제국의 위기 자동 업데이트 (구글 플레이 인앱 업데이트, "즉시 업데이트").
 *
 * 플레이 스토어에게 직접 "이 폰에 깔린 것보다 새 버전이 있어요?" 하고 물어봐요.
 * 있으면 플레이가 만든 전체 화면 업데이트 창을 띄워요. 다 받으면 플레이가 게임을 다시 켜요.
 * 그래서 원격 설정 숫자(latest_version_code)를 사람이 올리지 않아도 돼요.
 *
 * 게임(scripts/play_update.gd)에서만 불러요.
 *
 * 신호(시그널):
 *   update_checked(state: String, available_code: int)
 *       state = "none"(최신이에요) / "available"(새 버전 있음, 즉시 업데이트 가능)
 *             / "available_no_immediate"(새 버전은 있는데 지금 즉시 업데이트를 못 해요, 스토어로 보내요)
 *             / "in_progress"(업데이트를 받는 중이었어요, 창을 다시 띄워요)
 *   update_finished(result: String)   result = "ok" / "canceled" / "failed"
 *   update_error(message: String)     플레이에 못 물어봤어요 (플레이에서 받지 않은 앱, 인터넷 없음 등)
 */
public class DdongUpdate extends GodotPlugin {
    private static final String TAG = "DdongUpdate";
    private static final int REQ_IMMEDIATE = 7421;

    private AppUpdateManager manager;
    private AppUpdateInfo lastInfo;

    public DdongUpdate(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "DdongUpdate";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("update_checked", String.class, Integer.class));
        s.add(new SignalInfo("update_finished", String.class));
        s.add(new SignalInfo("update_error", String.class));
        return s;
    }

    private AppUpdateManager manager(Activity activity) {
        if (manager == null) manager = AppUpdateManagerFactory.create(activity.getApplicationContext());
        return manager;
    }

    /** 플레이에게 새 버전이 있는지 물어봐요. 결과는 update_checked 또는 update_error. */
    @UsedByGodot
    public void check_update() {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("update_error", "no activity");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                manager(activity).getAppUpdateInfo().addOnCompleteListener(t -> {
                    if (!t.isSuccessful() || t.getResult() == null) {
                        Exception e = t.getException();
                        emitSignal("update_error", e == null ? "unknown" : String.valueOf(e.getMessage()));
                        return;
                    }
                    AppUpdateInfo info = t.getResult();
                    lastInfo = info;
                    int avail = info.updateAvailability();
                    int code = info.availableVersionCode();
                    String state;
                    if (avail == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS) {
                        state = "in_progress";
                    } else if (avail == UpdateAvailability.UPDATE_AVAILABLE) {
                        state = info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE) ? "available" : "available_no_immediate";
                    } else {
                        state = "none";
                    }
                    emitSignal("update_checked", state, code);
                });
            } catch (Throwable e) {
                Log.w(TAG, "check failed", e);
                emitSignal("update_error", String.valueOf(e.getMessage()));
            }
        });
    }

    /**
     * 플레이의 즉시 업데이트 창을 띄워요 (check_update 가 available/in_progress 를 준 뒤).
     * 띄우지 못하면 update_finished("failed").
     */
    @UsedByGodot
    public void start_immediate() {
        final Activity activity = getActivity();
        if (activity == null || lastInfo == null) {
            emitSignal("update_finished", "failed");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                boolean started = manager(activity).startUpdateFlowForResult(
                    lastInfo, activity,
                    AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(),
                    REQ_IMMEDIATE);
                // 한 번 쓴 정보는 다시 못 써요: 다음에는 다시 물어봐요
                lastInfo = null;
                if (!started) emitSignal("update_finished", "failed");
            } catch (Throwable e) {
                Log.w(TAG, "start failed", e);
                lastInfo = null;
                emitSignal("update_finished", "failed");
            }
        });
    }

    @Override
    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        super.onMainActivityResult(requestCode, resultCode, data);
        if (requestCode != REQ_IMMEDIATE) return;
        // 즉시 업데이트가 끝나면 플레이가 게임을 다시 켜서 보통 여기까지 오지 않아요.
        // 여기 오면 사람이 뒤로 가기로 닫았거나(canceled) 받다가 문제가 생긴 거예요.
        String r = resultCode == Activity.RESULT_OK ? "ok"
            : resultCode == Activity.RESULT_CANCELED ? "canceled" : "failed";
        emitSignal("update_finished", r);
    }
}
