"""R15 poses for the ability icons. Joint angles (x, y, z) in degrees, see r15.py.

Signs: shoulder/hip X negative = swing forward, knee X positive = bend back, elbow X negative = bend forward.
Right arm outward = shoulder Z negative, left arm outward = Z positive. Waist Y positive = right shoulder forward.
Icons turn the caster ~80 degrees so it faces screen right in a 3/4 view.
"""

IDLE = {"RightShoulder": (0, 0, -6), "LeftShoulder": (0, 0, 6)}

PUNCH = {"Waist": (4, 28, 0), "Neck": (0, -24, 0),
         "RightShoulder": (-92, 0, 8), "RightElbow": (-2, 0, 0),
         "LeftShoulder": (-20, 0, 20), "LeftElbow": (-105, 0, 0),
         "LeftHip": (-35, 0, 6), "LeftKnee": (30, 0, 0), "RightHip": (25, 0, -6), "RightKnee": (25, 0, 0)}

BEAM = {"Waist": (6, 0, 0), "Neck": (-4, 0, 0),
        "RightShoulder": (-86, 0, 16), "RightElbow": (-4, 0, 0), "RightWrist": (-40, 0, 0),
        "LeftShoulder": (-86, 0, -16), "LeftElbow": (-4, 0, 0), "LeftWrist": (-40, 0, 0),
        "LeftHip": (-32, 0, 8), "LeftKnee": (34, 0, 0), "RightHip": (28, 0, -8), "RightKnee": (22, 0, 0)}

THROW = {"Waist": (-6, 18, 0), "Neck": (-10, -14, 0),
         "RightShoulder": (-165, 0, -12), "RightElbow": (-35, 0, 0),
         "LeftShoulder": (-70, 0, 18), "LeftElbow": (-20, 0, 0),
         "LeftHip": (-35, 0, 6), "LeftKnee": (25, 0, 0), "RightHip": (28, 0, -6), "RightKnee": (30, 0, 0)}

PALM = {"Waist": (4, 15, 0), "Neck": (0, -12, 0),
        "RightShoulder": (-88, 0, 6), "RightElbow": (-6, 0, 0), "RightWrist": (-75, 0, 0),
        "LeftShoulder": (-15, 0, 25), "LeftElbow": (-60, 0, 0),
        "LeftHip": (-28, 0, 8), "LeftKnee": (25, 0, 0), "RightHip": (22, 0, -8), "RightKnee": (20, 0, 0)}

SKY = {"Waist": (-8, 0, 0), "Neck": (-28, 0, 0),
       "RightShoulder": (-172, 0, -12), "RightElbow": (-4, 0, 0),
       "LeftShoulder": (5, 0, 35), "LeftElbow": (-30, 0, 0),
       "LeftHip": (-15, 0, 14), "LeftKnee": (12, 0, 0), "RightHip": (12, 0, -14), "RightKnee": (12, 0, 0)}

BOTH_UP = {"Waist": (-8, 0, 0), "Neck": (-25, 0, 0),
           "RightShoulder": (-160, 0, -28), "RightElbow": (-10, 0, 0),
           "LeftShoulder": (-160, 0, 28), "LeftElbow": (-10, 0, 0),
           "LeftHip": (0, 0, 16), "LeftKnee": (8, 0, 0), "RightHip": (0, 0, -16), "RightKnee": (8, 0, 0)}

PULL = {"Waist": (-16, 10, 0), "Neck": (8, -8, 0),
        "RightShoulder": (-60, 0, 8), "RightElbow": (-70, 0, 0),
        "LeftShoulder": (-82, 0, -10), "LeftElbow": (-8, 0, 0),
        "LeftHip": (-40, 0, 6), "LeftKnee": (35, 0, 0), "RightHip": (30, 0, -6), "RightKnee": (15, 0, 0)}

DASH = {"Neck": (-22, 0, 0),
        "RightShoulder": (55, 0, -12), "RightElbow": (-25, 0, 0),
        "LeftShoulder": (45, 0, 12), "LeftElbow": (-25, 0, 0),
        "RightHip": (-75, 0, -4), "RightKnee": (95, 0, 0), "LeftHip": (45, 0, 4), "LeftKnee": (55, 0, 0)}

SLAM = {"Waist": (28, -15, 0), "Neck": (-26, 12, 0),
        "RightShoulder": (-35, 0, -6), "RightElbow": (-5, 0, 0),
        "LeftShoulder": (55, 0, 50), "LeftElbow": (-55, 0, 0),
        "RightHip": (-75, 0, -10), "RightKnee": (85, 0, 0), "RightAnkle": (-10, 0, 0),
        "LeftHip": (15, 0, 14), "LeftKnee": (95, 0, 0), "LeftAnkle": (-5, 0, 0)}

CROUCH_CAST = {"Waist": (22, 0, 0), "Neck": (-20, 0, 0),
               "RightShoulder": (-60, 0, -14), "RightElbow": (-10, 0, 0), "RightWrist": (-50, 0, 0),
               "LeftShoulder": (-60, 0, 14), "LeftElbow": (-10, 0, 0), "LeftWrist": (-50, 0, 0),
               "RightHip": (-60, 0, -10), "RightKnee": (75, 0, 0), "LeftHip": (-20, 0, 12), "LeftKnee": (60, 0, 0)}

LEAP = {"Waist": (10, 0, 0), "Neck": (-15, 0, 0),
        "RightShoulder": (-150, 0, -20), "RightElbow": (-40, 0, 0),
        "LeftShoulder": (-150, 0, 20), "LeftElbow": (-40, 0, 0),
        "RightHip": (-80, 0, -6), "RightKnee": (100, 0, 0), "LeftHip": (-40, 0, 6), "LeftKnee": (110, 0, 0)}

FLY = {"Neck": (-40, 0, 0),
       "RightShoulder": (-175, 0, -4), "RightElbow": (0, 0, 0),
       "LeftShoulder": (10, 0, 10), "LeftElbow": (-10, 0, 0),
       "RightHip": (8, 0, -4), "RightKnee": (25, 0, 0), "LeftHip": (15, 0, 4), "LeftKnee": (40, 0, 0)}

# victims
SHOCKED = {"RightShoulder": (-15, 0, -70), "RightElbow": (-40, 0, 0), "LeftShoulder": (-10, 0, 78),
           "LeftElbow": (-35, 0, 0), "RightHip": (0, 0, -18), "RightKnee": (20, 0, 0), "LeftHip": (0, 0, 20),
           "LeftKnee": (15, 0, 0), "Neck": (-18, 0, 10), "Waist": (-8, 0, 0)}
FLUNG = {"Waist": (-20, 0, 0), "Neck": (-30, 0, 0),
         "RightShoulder": (-150, 0, -40), "RightElbow": (-20, 0, 0), "LeftShoulder": (-130, 0, 50),
         "LeftElbow": (-30, 0, 0), "RightHip": (-50, 0, -10), "RightKnee": (60, 0, 0), "LeftHip": (-20, 0, 15),
         "LeftKnee": (70, 0, 0)}
STUCK = {"Waist": (10, 0, 0), "Neck": (10, 0, 0),
         "RightShoulder": (-60, 0, -45), "RightElbow": (-50, 0, 0), "LeftShoulder": (-70, 0, 45),
         "LeftElbow": (-50, 0, 0), "RightHip": (-10, 0, -6), "LeftHip": (-5, 0, 6)}
COVER = {"Waist": (12, 0, 0), "Neck": (15, 0, 0),
         "RightShoulder": (-120, 0, 15), "RightElbow": (-100, 0, 0), "LeftShoulder": (-120, 0, -15),
         "LeftElbow": (-100, 0, 0), "RightHip": (-20, 0, -8), "RightKnee": (30, 0, 0), "LeftHip": (5, 0, 8),
         "LeftKnee": (20, 0, 0)}
FROZEN = {"RightShoulder": (-35, 0, -55), "RightElbow": (-70, 0, 0), "LeftShoulder": (-25, 0, 75),
          "LeftElbow": (-55, 0, 0), "RightHip": (-28, 0, -6), "RightKnee": (45, 0, 0), "LeftHip": (12, 0, 8),
          "LeftKnee": (10, 0, 0), "Waist": (8, 10, 0), "Neck": (-14, -12, 0)}
