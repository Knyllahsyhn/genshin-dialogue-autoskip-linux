from genshin_autoskip import detector


def test_scale_point_identity_at_reference_resolution():
    assert detector.scale_point((84, 46), 1920, 1080) == (84, 46)


def test_scale_point_to_1440p():
    # 84/1920*2560 = 112.0 ; 46/1080*1440 = 61.33 -> 61
    assert detector.scale_point((84, 46), 2560, 1440) == (112, 61)


def test_scaled_checkpoints_contains_all_checkpoints():
    points = detector.scaled_checkpoints(1920, 1080)
    assert points == {
        "playing_icon": (84, 46),
        "dialogue_icon_lower": (1301, 808),
        "dialogue_icon_higher": (1301, 790),
        "loading_screen": (1200, 700),
        "narration_arrow": (960, 1023),
        "narration_black_left": (150, 150),
        "narration_black_right": (1770, 150),
    }


def test_color_matches_exact_and_with_tolerance():
    assert detector.color_matches((236, 229, 216), (236, 229, 216))
    assert detector.color_matches((246, 219, 216), (236, 229, 216))  # ±10 ok
    assert not detector.color_matches((247, 229, 216), (236, 229, 216))  # 11 off


def test_patch_matches_fraction_threshold():
    white, black = (255, 255, 255), (0, 0, 0)
    # 2 of 4 white = 50% >= 34%
    assert detector.patch_matches([white, white, black, black], white, 10, 0.34)
    # 1 of 4 white = 25% < 34%
    assert not detector.patch_matches([white, black, black, black], white, 10, 0.34)
    # all white
    assert detector.patch_matches([white] * 9, white, 10, 0.34)
    # empty patch never matches
    assert not detector.patch_matches([], white, 10, 0.34)


def _px(
    playing=(0, 0, 0),
    lower=(0, 0, 0),
    higher=(0, 0, 0),
    loading=(0, 0, 0),
    arrow=(0, 0, 0),
    left=(0, 0, 0),
    right=(0, 0, 0),
):
    # each checkpoint is now a patch (list of pixels); a solid 1-pixel patch
    # matches iff its single pixel matches, keeping these cases readable.
    return {
        "playing_icon": [playing],
        "dialogue_icon_lower": [lower],
        "dialogue_icon_higher": [higher],
        "loading_screen": [loading],
        "narration_arrow": [arrow],
        "narration_black_left": [left],
        "narration_black_right": [right],
    }


def test_decide_without_pixels_is_none():
    assert detector.decide(None) is None


def test_decide_nothing_detected_is_none():
    assert detector.decide(_px()) is None


def test_decide_running_dialogue_is_skip():
    assert detector.decide(_px(playing=(236, 229, 216))) == "skip"


def test_decide_visible_options_is_confirm():
    assert detector.decide(_px(lower=(255, 255, 255))) == "confirm"
    assert detector.decide(_px(higher=(255, 255, 255))) == "confirm"


def test_decide_options_beat_skip():
    px = _px(playing=(236, 229, 216), lower=(255, 255, 255))
    assert detector.decide(px) == "confirm"


def test_decide_loading_screen_blocks_everything():
    px = _px(playing=(236, 229, 216), lower=(255, 255, 255), loading=(255, 255, 255))
    assert detector.decide(px) is None


from genshin_autoskip.config import Config


def test_decide_confirm_disabled_via_config():
    cfg = Config(auto_confirm=False)
    assert detector.decide(_px(lower=(255, 255, 255)), cfg) is None
    assert detector.decide(_px(higher=(255, 255, 255)), cfg) is None
    # skipping is unaffected
    assert detector.decide(_px(playing=(236, 229, 216)), cfg) == "skip"


def test_decide_custom_color_and_tolerance():
    cfg = Config(playing_icon_color=(10, 10, 10), color_tolerance=0)
    assert detector.decide(_px(playing=(10, 10, 10)), cfg) == "skip"
    assert detector.decide(_px(playing=(11, 10, 10)), cfg) is None
    assert detector.decide(_px(playing=(236, 229, 216)), cfg) is None


def test_decide_narration_screen_is_skip():
    assert detector.decide(_px(arrow=(255, 193, 4))) == "skip"
    cfg = Config(narration_skip=False)
    assert detector.decide(_px(arrow=(255, 193, 4)), cfg) is None


def test_decide_narration_needs_black_corners():
    assert detector.decide(_px(arrow=(255, 193, 4), left=(40, 40, 40))) is None
    assert detector.decide(_px(arrow=(255, 193, 4), right=(40, 40, 40))) is None


def test_scaled_checkpoints_custom_map():
    points = detector.scaled_checkpoints(1920, 1080, {"playing_icon": (100, 50)})
    assert points == {"playing_icon": (100, 50)}
