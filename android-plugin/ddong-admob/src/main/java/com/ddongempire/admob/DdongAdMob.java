package com.ddongempire.admob;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.ads.mediation.admob.AdMobAdapter;
import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * 똥제국의 위기 보상형 광고 (구글 애드몹).
 *
 * 게임(scripts/ads.gd)에서만 불러요. 보상형 광고 하나만 다뤄요.
 * - 맞춤 광고는 꺼요 (모든 광고 요청에 npa=1).
 * - 광고 내용 등급은 PG(보호자 안내)까지만 받아요.
 * - 광고 ID 권한은 AndroidManifest.xml 에서 빼요.
 *
 * 신호(시그널):
 *   initialized()
 *   rewarded_loaded()
 *   rewarded_failed_to_load(code: int, message: String)
 *   rewarded_shown()
 *   rewarded_failed_to_show(code: int, message: String)
 *   rewarded_earned(type: String, amount: int)   <- 끝까지 봤을 때만 와요
 *   rewarded_closed()
 */
public class DdongAdMob extends GodotPlugin {
    private static final String TAG = "DdongAdMob";

    private RewardedAd rewardedAd = null;
    private boolean loading = false;
    private boolean initialized = false;

    public DdongAdMob(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "DdongAdMob";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("initialized"));
        s.add(new SignalInfo("rewarded_loaded"));
        s.add(new SignalInfo("rewarded_failed_to_load", Integer.class, String.class));
        s.add(new SignalInfo("rewarded_shown"));
        s.add(new SignalInfo("rewarded_failed_to_show", Integer.class, String.class));
        s.add(new SignalInfo("rewarded_earned", String.class, Integer.class));
        s.add(new SignalInfo("rewarded_closed"));
        return s;
    }

    /** 광고 SDK를 한 번 켜요. 끝나면 initialized 신호. */
    @UsedByGodot
    public void initialize() {
        final Activity activity = getActivity();
        if (activity == null) return;
        if (initialized) {
            emitSignal("initialized");
            return;
        }
        RequestConfiguration conf = MobileAds.getRequestConfiguration().toBuilder()
                // 가족 정책(2026-12-24 구글 '부정확한 타겟층' 거절): 모든 이용자를 어린이로 다뤄요
                .setTagForChildDirectedTreatment(RequestConfiguration.TAG_FOR_CHILD_DIRECTED_TREATMENT_TRUE)
                .setTagForUnderAgeOfConsent(RequestConfiguration.TAG_FOR_UNDER_AGE_OF_CONSENT_TRUE)
                .setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_G)
                .build();
        MobileAds.setRequestConfiguration(conf);
        new Thread(() -> MobileAds.initialize(activity, status -> {
            initialized = true;
            emitSignal("initialized");
        })).start();
    }

    /** 보상형 광고를 미리 불러와요. 끝나면 rewarded_loaded 또는 rewarded_failed_to_load. */
    @UsedByGodot
    public void load_rewarded(final String adUnitId) {
        final Activity activity = getActivity();
        if (activity == null) return;
        if (rewardedAd != null) {
            emitSignal("rewarded_loaded");
            return;
        }
        if (loading) return;
        loading = true;
        runOnUiThread(() -> {
            Bundle extras = new Bundle();
            extras.putString("npa", "1"); // 맞춤 광고 끄기
            AdRequest request = new AdRequest.Builder()
                    .addNetworkExtrasBundle(AdMobAdapter.class, extras)
                    .build();
            RewardedAd.load(activity, adUnitId, request, new RewardedAdLoadCallback() {
                @Override
                public void onAdLoaded(@NonNull RewardedAd ad) {
                    loading = false;
                    rewardedAd = ad;
                    emitSignal("rewarded_loaded");
                }

                @Override
                public void onAdFailedToLoad(@NonNull LoadAdError error) {
                    loading = false;
                    rewardedAd = null;
                    Log.w(TAG, "load failed: " + error.getCode() + " " + error.getMessage());
                    emitSignal("rewarded_failed_to_load", error.getCode(), error.getMessage());
                }
            });
        });
    }

    @UsedByGodot
    public boolean is_rewarded_loaded() {
        return rewardedAd != null;
    }

    /** 불러온 광고를 보여 줘요. 끝까지 보면 rewarded_earned, 닫으면 rewarded_closed. */
    @UsedByGodot
    public void show_rewarded() {
        final Activity activity = getActivity();
        final RewardedAd ad = rewardedAd;
        if (activity == null || ad == null) {
            emitSignal("rewarded_failed_to_show", -1, "not loaded");
            return;
        }
        rewardedAd = null; // 한 번 보여 준 광고는 다시 못 써요
        runOnUiThread(() -> {
            ad.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override
                public void onAdShowedFullScreenContent() {
                    emitSignal("rewarded_shown");
                }

                @Override
                public void onAdFailedToShowFullScreenContent(@NonNull AdError error) {
                    emitSignal("rewarded_failed_to_show", error.getCode(), error.getMessage());
                }

                @Override
                public void onAdDismissedFullScreenContent() {
                    emitSignal("rewarded_closed");
                }
            });
            ad.show(activity, rewardItem ->
                    emitSignal("rewarded_earned", rewardItem.getType(), rewardItem.getAmount()));
        });
    }
}
