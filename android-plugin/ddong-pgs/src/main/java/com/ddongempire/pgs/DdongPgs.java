package com.ddongempire.pgs;

import android.app.Activity;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.gms.games.GamesSignInClient;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;
import com.google.android.gms.games.SnapshotsClient;
import com.google.android.gms.games.snapshot.Snapshot;
import com.google.android.gms.games.snapshot.SnapshotMetadataChange;
import com.google.android.gms.tasks.Task;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.nio.charset.StandardCharsets;
import java.util.HashSet;
import java.util.Set;

/**
 * 똥제국의 위기 클라우드 저장 (구글 Play 게임즈 서비스 v2, 저장된 게임).
 *
 * 게임(scripts/cloud_save.gd)에서만 불러요. 저장 슬롯 하나에 save.cfg 글을 통째로 올려요.
 * 구글 계정 로그인은 Play 게임즈가 앱을 켤 때 알아서 해요(자동 로그인).
 *
 * 신호(시그널):
 *   signed_in(ok: bool)                     <- 로그인 확인/로그인 버튼 결과
 *   cloud_loaded(data: String, found: bool) <- found=false 면 아직 클라우드에 저장이 없어요
 *   cloud_saved()
 *   cloud_failed(op: String, message: String)  op = "load", "save", "signin"
 */
public class DdongPgs extends GodotPlugin {
    private static final String TAG = "DdongPgs";

    private boolean sdkReady = false;

    public DdongPgs(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "DdongPgs";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("signed_in", Boolean.class));
        s.add(new SignalInfo("cloud_loaded", String.class, Boolean.class));
        s.add(new SignalInfo("cloud_saved"));
        s.add(new SignalInfo("cloud_failed", String.class, String.class));
        return s;
    }

    private boolean ensureSdk(Activity activity) {
        if (sdkReady) return true;
        try {
            PlayGamesSdk.initialize(activity.getApplicationContext());
            sdkReady = true;
        } catch (Throwable t) {
            // 프로젝트 ID가 없거나 잘못되면 여기서 멈추지 않고 그냥 기기 저장만 써요
            Log.w(TAG, "Play Games SDK init failed", t);
        }
        return sdkReady;
    }

    /** 자동 로그인이 되었는지 확인해요. 결과는 signed_in 신호. */
    @UsedByGodot
    public void check_signed_in() {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("signed_in", false);
            return;
        }
        activity.runOnUiThread(() -> {
            GamesSignInClient c = PlayGames.getGamesSignInClient(activity);
            c.isAuthenticated().addOnCompleteListener(t -> {
                boolean ok = t.isSuccessful() && t.getResult() != null && t.getResult().isAuthenticated();
                emitSignal("signed_in", ok);
                if (!t.isSuccessful()) emitSignal("cloud_failed", "signin", msg(t));
            });
        });
    }

    /** 사람이 버튼을 눌렀을 때만 불러요: 구글 로그인 창을 띄워요. 결과는 signed_in 신호. */
    @UsedByGodot
    public void sign_in() {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("signed_in", false);
            return;
        }
        activity.runOnUiThread(() -> {
            GamesSignInClient c = PlayGames.getGamesSignInClient(activity);
            c.signIn().addOnCompleteListener(t -> {
                boolean ok = t.isSuccessful() && t.getResult() != null && t.getResult().isAuthenticated();
                emitSignal("signed_in", ok);
                if (!ok) emitSignal("cloud_failed", "signin", msg(t));
            });
        });
    }

    /** 저장 슬롯을 읽어요. 결과는 cloud_loaded 또는 cloud_failed("load", ...). */
    @UsedByGodot
    public void load_cloud(final String slot) {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("cloud_failed", "load", "no sdk");
            return;
        }
        activity.runOnUiThread(() -> {
            final SnapshotsClient client = PlayGames.getSnapshotsClient(activity);
            open(client, slot).addOnCompleteListener(t -> {
                if (!t.isSuccessful() || t.getResult() == null) {
                    emitSignal("cloud_failed", "load", msg(t));
                    return;
                }
                Snapshot snap = t.getResult();
                try {
                    byte[] bytes = snap.getSnapshotContents().readFully();
                    String data = bytes == null ? "" : new String(bytes, StandardCharsets.UTF_8);
                    client.discardAndClose(snap);
                    emitSignal("cloud_loaded", data, !data.isEmpty());
                } catch (Exception e) {
                    client.discardAndClose(snap);
                    emitSignal("cloud_failed", "load", String.valueOf(e.getMessage()));
                }
            });
        });
    }

    /** 저장 슬롯에 글을 통째로 써요. 결과는 cloud_saved 또는 cloud_failed("save", ...). */
    @UsedByGodot
    public void save_cloud(final String slot, final String data, final String description) {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("cloud_failed", "save", "no sdk");
            return;
        }
        activity.runOnUiThread(() -> {
            final SnapshotsClient client = PlayGames.getSnapshotsClient(activity);
            open(client, slot).addOnCompleteListener(t -> {
                if (!t.isSuccessful() || t.getResult() == null) {
                    emitSignal("cloud_failed", "save", msg(t));
                    return;
                }
                Snapshot snap = t.getResult();
                snap.getSnapshotContents().writeBytes(data.getBytes(StandardCharsets.UTF_8));
                SnapshotMetadataChange change = new SnapshotMetadataChange.Builder()
                    .setDescription(description)
                    .build();
                client.commitAndClose(snap, change).addOnCompleteListener(c -> {
                    if (c.isSuccessful()) emitSignal("cloud_saved");
                    else emitSignal("cloud_failed", "save", msg(c));
                });
            });
        });
    }

    /**
     * 슬롯을 열어요. 두 기기에서 동시에 저장해 충돌이 나면 가장 최근에 바뀐 쪽으로 정리해요
     * (게임 쪽에서도 저장 시각을 비교해요).
     */
    private Task<Snapshot> open(final SnapshotsClient client, final String slot) {
        return client.open(slot, true, SnapshotsClient.RESOLUTION_POLICY_MOST_RECENTLY_MODIFIED)
            .continueWithTask(t -> resolve(client, t, 0));
    }

    private Task<Snapshot> resolve(final SnapshotsClient client,
                                   Task<SnapshotsClient.DataOrConflict<Snapshot>> t, final int tries) throws Exception {
        if (!t.isSuccessful()) throw t.getException() != null ? t.getException() : new Exception("open failed");
        SnapshotsClient.DataOrConflict<Snapshot> r = t.getResult();
        if (!r.isConflict()) {
            return com.google.android.gms.tasks.Tasks.forResult(r.getData());
        }
        if (tries >= 3) throw new Exception("conflict");
        SnapshotsClient.SnapshotConflict conflict = r.getConflict();
        Snapshot a = conflict.getSnapshot();
        Snapshot b = conflict.getConflictingSnapshot();
        Snapshot keep = a.getMetadata().getLastModifiedTimestamp() >= b.getMetadata().getLastModifiedTimestamp() ? a : b;
        return client.resolveConflict(conflict.getConflictId(), keep)
            .continueWithTask(n -> resolve(client, n, tries + 1));
    }

    private static String msg(Task<?> t) {
        Exception e = t.getException();
        return e == null ? "unknown" : String.valueOf(e.getMessage());
    }
}
