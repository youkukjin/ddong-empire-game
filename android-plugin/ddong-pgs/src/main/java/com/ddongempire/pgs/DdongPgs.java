package com.ddongempire.pgs;

import android.app.Activity;
import android.util.Log;
import android.view.View;

import androidx.annotation.NonNull;

import com.google.android.gms.common.api.ApiException;
import com.google.android.gms.common.api.CommonStatusCodes;
import com.google.android.gms.games.GamesSignInClient;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;
import com.google.android.gms.games.LeaderboardsClient;
import com.google.android.gms.games.SnapshotsClient;
import com.google.android.gms.games.leaderboard.LeaderboardScore;
import com.google.android.gms.games.leaderboard.LeaderboardScoreBuffer;
import com.google.android.gms.games.leaderboard.LeaderboardVariant;
import com.google.android.gms.games.leaderboard.ScoreSubmissionData;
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

import org.json.JSONArray;
import org.json.JSONObject;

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
 *   board_loaded(id: String, json: String)     <- 세계 순위표 (load_board 결과, json 모양은 load_board 설명)
 *   board_failed(id: String, message: String)
 *   score_submitted(id: String, ok: bool, message: String)  <- submit_score 결과 (진단용, ok면 message = "새 최고"/"기존 기록 유지")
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
        s.add(new SignalInfo("board_loaded", String.class, String.class));
        s.add(new SignalInfo("board_failed", String.class, String.class));
        s.add(new SignalInfo("score_submitted", String.class, Boolean.class, String.class));
        return s;
    }

    /**
     * 앱이 켜질 때 바로 Play 게임즈를 준비해요. 구글의 자동 로그인(과 "~님, 안녕하세요" 인사)은
     * 화면이 처음 뜰 때 일어나서, 늦게 준비하면 첫 확인이 '로그인 안 됨'으로 나왔어요 (2026-12-01).
     */
    @Override
    public View onMainCreate(Activity activity) {
        if (activity != null) ensureSdk(activity);
        return super.onMainCreate(activity);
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
                if (!ok) {
                    if (!t.isSuccessful()) {
                        emitSignal("cloud_failed", "signin", msg(t));
                    } else {
                        // 오류 없이 '로그인 안 됨'만 오면 이유를 알 수 없어요("unknown").
                        // 플레이어 정보를 한 번 물어보면 구글이 진짜 이유 코드를 줘요 (예: 10 DEVELOPER_ERROR = 콘솔 설정 문제).
                        diagnose(activity);
                    }
                }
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
     * 세계 순위표(Play 게임즈 순위표)에 점수를 올려요. 로그인이 안 되어 있으면 아무 일도 안 해요.
     * 인터넷이 없으면 구글이 알아서 모아 뒀다가 올려 줘요. tag = 영웅 이름표와 나라 (최대 64자).
     */
    @UsedByGodot
    public void submit_score(final String boardId, final long score, final String tag) {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("score_submitted", boardId, false, "no sdk");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                // 결과를 알 수 있게 바로 올리기(Immediate)를 써요. 결과는 score_submitted 신호.
                PlayGames.getLeaderboardsClient(activity).submitScoreImmediate(boardId, score, tag)
                    .addOnCompleteListener(t -> {
                        if (!t.isSuccessful() || t.getResult() == null) {
                            emitSignal("score_submitted", boardId, false, msg(t));
                            return;
                        }
                        ScoreSubmissionData.Result r = t.getResult().getScoreResult(LeaderboardVariant.TIME_SPAN_ALL_TIME);
                        emitSignal("score_submitted", boardId, true,
                            r != null && r.newBest ? "new best" : "kept old best");
                    });
            } catch (Throwable t) {
                Log.w(TAG, "submitScore failed", t);
                emitSignal("score_submitted", boardId, false, t.getClass().getSimpleName());
            }
        });
    }

    /**
     * 순위표 위쪽 count 명과 내 순위를 읽어요. 결과는 board_loaded(id, json) 또는 board_failed(id, 이유).
     * json = {"top":[{"rank":1,"name":"...","score":123000,"tag":"..."}, ...], "me":{"rank":7,"score":..,"tag":".."} 또는 null}
     */
    @UsedByGodot
    public void load_board(final String boardId, final int count) {
        final Activity activity = getActivity();
        if (activity == null || !ensureSdk(activity)) {
            emitSignal("board_failed", boardId, "no sdk");
            return;
        }
        activity.runOnUiThread(() -> {
            final LeaderboardsClient lb = PlayGames.getLeaderboardsClient(activity);
            lb.loadTopScores(boardId, LeaderboardVariant.TIME_SPAN_ALL_TIME,
                    LeaderboardVariant.COLLECTION_PUBLIC, count, true).addOnCompleteListener(t -> {
                if (!t.isSuccessful() || t.getResult() == null || t.getResult().get() == null) {
                    emitSignal("board_failed", boardId, msg(t));
                    return;
                }
                final JSONArray top = new JSONArray();
                LeaderboardsClient.LeaderboardScores scores = t.getResult().get();
                LeaderboardScoreBuffer buf = scores.getScores();
                try {
                    for (int i = 0; i < buf.getCount(); i++) {
                        LeaderboardScore s = buf.get(i);
                        top.put(entry(s));
                    }
                } catch (Exception e) {
                    buf.release();
                    emitSignal("board_failed", boardId, String.valueOf(e.getMessage()));
                    return;
                }
                buf.release();
                lb.loadCurrentPlayerLeaderboardScore(boardId, LeaderboardVariant.TIME_SPAN_ALL_TIME,
                        LeaderboardVariant.COLLECTION_PUBLIC).addOnCompleteListener(m -> {
                    JSONObject out = new JSONObject();
                    try {
                        out.put("top", top);
                        if (m.isSuccessful() && m.getResult() != null && m.getResult().get() != null) {
                            out.put("me", entry(m.getResult().get()));
                        } else {
                            out.put("me", JSONObject.NULL);
                        }
                    } catch (Exception e) {
                        emitSignal("board_failed", boardId, String.valueOf(e.getMessage()));
                        return;
                    }
                    emitSignal("board_loaded", boardId, out.toString());
                });
            });
        });
    }

    private static JSONObject entry(LeaderboardScore s) throws Exception {
        JSONObject o = new JSONObject();
        o.put("rank", s.getRank());
        o.put("name", s.getScoreHolderDisplayName());
        o.put("score", s.getRawScore());
        o.put("tag", s.getScoreTag());
        return o;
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

    private void diagnose(final Activity activity) {
        try {
            PlayGames.getPlayersClient(activity).getCurrentPlayer().addOnCompleteListener(p -> {
                String why = p.isSuccessful() ? "NOT_SIGNED_IN (창 닫힘?)" : msg(p);
                Log.w(TAG, "sign-in not authenticated: " + why);
                emitSignal("cloud_failed", "signin", why);
            });
        } catch (Throwable e) {
            emitSignal("cloud_failed", "signin", "NOT_SIGNED_IN " + e.getClass().getSimpleName());
        }
    }

    /** 실패 이유를 사람이 볼 수 있게: ApiException 이면 상태 코드 번호와 이름을 같이 써요 (예: "8 INTERNAL_ERROR"). */
    private static String msg(Task<?> t) {
        Exception e = t.getException();
        if (e == null) return t.isCanceled() ? "CANCELED" : "unknown";
        Throwable c = e;
        while (c != null && !(c instanceof ApiException)) c = c.getCause();
        if (c instanceof ApiException) {
            int code = ((ApiException) c).getStatusCode();
            return code + " " + CommonStatusCodes.getStatusCodeString(code);
        }
        return e.getClass().getSimpleName() + ": " + e.getMessage();
    }
}
