display.setStatusBar(display.HiddenStatusBar)

-- VARIABLES BASE
local CX, CY = display.contentCenterX, display.contentCenterY
local W, H = display.contentWidth, display.contentHeight
math.randomseed(os.time())

-- FONDO
local fondo = display.newImageRect("bosque.jpg", W, H)
fondo.x, fondo.y = CX, CY

-- AUDIO
local biteSound = audio.loadSound("Bite.mp3")

-- ESCALADO PARA TABLETA
local minSide = math.min(W, H)
local SAFE_MARGIN = math.floor(minSide * 0.06)

local birdSize = math.floor(minSide * 0.22)
local appleSize = math.floor(minSide * 0.16)

local HIT_PAD = math.floor(minSide * 0.02)

-- MARCADOR
local score = 0
local scoreTxt = display.newText({
    text = "Manzanas: 0",
    x = SAFE_MARGIN,
    y = SAFE_MARGIN,
    font = native.systemFontBold,
    fontSize = math.floor(minSide * 0.05)
})
scoreTxt.anchorX, scoreTxt.anchorY = 0, 0
scoreTxt:setFillColor(1)

local function updateScore()
    scoreTxt.text = "Manzanas: " .. score
end

-- UTILIDADES
local function clamp(v, mn, mx)
    if v < mn then return mn end
    if v > mx then return mx end
    return v
end

-- PAJARO
local birdGroup = display.newGroup()
birdGroup.x, birdGroup.y = CX, CY

local birdA = display.newImageRect(birdGroup, "parrot-a.png", birdSize, birdSize)
local birdB = display.newImageRect(birdGroup, "parrot-b.png", birdSize, birdSize)
birdB.alpha = 0

-- Aleteo
local flapState = false
timer.performWithDelay(160, function()
    flapState = not flapState
    transition.cancel(birdA)
    transition.cancel(birdB)

    if flapState then
        transition.to(birdA, { time=120, alpha=1 })
        transition.to(birdB, { time=120, alpha=0 })
    else
        transition.to(birdA, { time=120, alpha=0 })
        transition.to(birdB, { time=120, alpha=1 })
    end
end, 0)

-- MANZANA
local apple = display.newImageRect("apple.png", appleSize, appleSize)

local function randomApplePosition()
    apple.x = math.random(SAFE_MARGIN, W - SAFE_MARGIN)
    apple.y = math.random(SAFE_MARGIN * 2, H - SAFE_MARGIN)
end
randomApplePosition()

local appleBusy = false

-- COLISION
local function hit(a, b)
    local A, B = a.contentBounds, b.contentBounds
    return not (
        (A.xMax + HIT_PAD) < (B.xMin - HIT_PAD) or
        (A.xMin - HIT_PAD) > (B.xMax + HIT_PAD) or
        (A.yMax + HIT_PAD) < (B.yMin - HIT_PAD) or
        (A.yMin - HIT_PAD) > (B.yMax + HIT_PAD)
    )
end

-- EFECTO POP
local function pop(obj)
    transition.cancel(obj)
    obj.xScale, obj.yScale = 1, 1
    transition.to(obj, { time=90, xScale=1.12, yScale=1.12 })
    transition.to(obj, { time=120, delay=90, xScale=1, yScale=1 })
end

-- MORDIDA
local function biteApple()
    if appleBusy then return end
    appleBusy = true

    score = score + 1
    updateScore()

    audio.play(biteSound)
    apple.fill = { type="image", filename="apple2.png" }
    pop(apple)

    timer.performWithDelay(500, function()
        apple.fill = { type="image", filename="apple.png" }
        randomApplePosition()
        appleBusy = false
    end)
end

apple:addEventListener("tap", function()
    biteApple()
    return true
end)

-- MOVIMIENTO (GLIDE)
local targetX, targetY = birdGroup.x, birdGroup.y

local SMOOTH = 0.12
local BOB_AMP = 6
local BOB_SPEED = 0.12
local TILT_MAX = 18

local function setTarget(x, y)
    local half = birdSize * 0.5
    targetX = clamp(x, half + SAFE_MARGIN, W - half - SAFE_MARGIN)
    targetY = clamp(y, half + SAFE_MARGIN, H - half - SAFE_MARGIN)
end

Runtime:addEventListener("tap", function(e)
    if e.target == apple then return false end
    setTarget(e.x, e.y)
    return true
end)

birdGroup:addEventListener("touch", function(event)
    if event.phase == "began" then
        display.getCurrentStage():setFocus(event.target)
        event.target.isFocus = true
        setTarget(event.x, event.y)

    elseif event.target.isFocus then
        if event.phase == "moved" then
            setTarget(event.x, event.y)
        else
            display.getCurrentStage():setFocus(nil)
            event.target.isFocus = false
        end
    end
    return true
end)

-- LOOP PRINCIPAL
local t = 0
Runtime:addEventListener("enterFrame", function()
    t = t + 1

    local dx = targetX - birdGroup.x
    local dy = targetY - birdGroup.y

    birdGroup.x = birdGroup.x + dx * SMOOTH
    birdGroup.y = birdGroup.y + dy * SMOOTH

    birdGroup.y = birdGroup.y + math.sin(t * BOB_SPEED) * BOB_AMP

    -- CORRECCIÓN AQUÍ
    birdGroup.rotation = clamp(dx * 0.25, -TILT_MAX, TILT_MAX)

    if not appleBusy and hit(birdGroup, apple) then
        biteApple()
    end
end)

updateScore()