*** Settings ***
Documentation     Common browser, video recording, and demo helper keywords for Amoz Robot Framework suites.
Library           Browser
Library           OperatingSystem
Library           String

*** Variables ***
${VIDEO_DIR}           ${EXECDIR}${/}videos
${HEADLESS_OVERRIDE}   ${EMPTY}

*** Keywords ***
Resolve Headless Mode
    IF    '${HEADLESS_OVERRIDE}' != ''
        RETURN    ${HEADLESS_OVERRIDE}
    END
    RETURN    ${browser}[headless]

Open Demo Browser Session
    [Documentation]    Starts a browser context with optional .webm video recording for customer demos.
    [Arguments]    ${video_subdir}=session
    ${headless}=    Resolve Headless Mode
    ${target_video_dir}=    Set Variable    ${VIDEO_DIR}${/}${video_subdir}
    Create Directory    ${target_video_dir}
    Set Browser Timeout    ${browser}[timeout]
    New Browser
    ...    browser=${browser}[type]
    ...    headless=${headless}
    ...    slowMo=${browser}[slow_mo]
    ${viewport}=    Create Dictionary
    ...    width=${browser}[viewport_width]
    ...    height=${browser}[viewport_height]
    IF    ${browser}[record_video]
        ${record_cfg}=    Create Dictionary
        ...    dir=${target_video_dir}
        ...    size=${viewport}
        New Context    viewport=${viewport}    recordVideo=${record_cfg}
    ELSE
        New Context    viewport=${viewport}
    END
    New Page    about:blank

Open Demo Persistent Browser Session
    [Documentation]    Starts a persistent browser context (keeps Facebook login/session) with optional .webm recording.
    [Arguments]    ${video_subdir}=session    ${profile_dir}=${browser}[fb_profile_dir]
    IF    '${profile_dir}' == ''
        Open Demo Browser Session    video_subdir=${video_subdir}
        RETURN
    END
    ${headless}=    Resolve Headless Mode
    ${target_video_dir}=    Set Variable    ${VIDEO_DIR}${/}${video_subdir}
    ${abs_profile_dir}=    Normalize Path    ${EXECDIR}${/}${profile_dir}
    ${abs_profile_dir}=    Replace String    ${abs_profile_dir}    \\    /
    Create Directory    ${target_video_dir}
    Create Directory    ${abs_profile_dir}
    Set Browser Timeout    ${browser}[timeout]
    ${viewport}=    Create Dictionary
    ...    width=${browser}[viewport_width]
    ...    height=${browser}[viewport_height]
    IF    ${browser}[record_video]
        ${record_cfg}=    Create Dictionary
        ...    dir=${target_video_dir}
        ...    size=${viewport}
        New Persistent Context
        ...    userDataDir=${abs_profile_dir}
        ...    browser=${browser}[type]
        ...    headless=${headless}
        ...    slowMo=${browser}[slow_mo]
        ...    viewport=${viewport}
        ...    recordVideo=${record_cfg}
    ELSE
        New Persistent Context
        ...    userDataDir=${abs_profile_dir}
        ...    browser=${browser}[type]
        ...    headless=${headless}
        ...    slowMo=${browser}[slow_mo]
        ...    viewport=${viewport}
    END

Close Demo Browser Session
    [Documentation]    Closes page, context, and browser cleanly so the .webm video file is finalized on disk.
    Close Context
    Close Browser

Capture Failure Screenshot And Close
    [Documentation]    Captures a screenshot when any test fails, then finalizes the video recording.
    [Arguments]    ${name}=failure
    IF    '${SUITE STATUS}' == 'FAIL'
        Run Keyword And Ignore Error    Take Screenshot    filename=${name}    fullPage=True
    END
    Close Demo Browser Session

Show Demo Step Banner
    [Documentation]    Displays a temporary Vietnamese overlay banner on screen so viewers can follow the recorded demo.
    [Arguments]    ${step_title}    ${pause}=${browser}[pause_between_steps]
    Log To Console    \n[DEMO] ${step_title}
    ${escaped}=    Replace String    ${step_title}    '    \\'
    TRY
        Evaluate JavaScript    ${None}
        ...    () => {
        ...        const id = 'amoz-robot-demo-banner';
        ...        let el = document.getElementById(id);
        ...        if (!el) {
        ...            el = document.createElement('div');
        ...            el.id = id;
        ...            el.style.cssText = 'position:fixed;bottom:16px;left:50%;transform:translateX(-50%);z-index:2147483647;background:rgba(17,24,39,0.92);color:#fff;padding:10px 20px;border-radius:999px;font-family:system-ui,sans-serif;font-size:14px;font-weight:600;box-shadow:0 8px 24px rgba(0,0,0,0.28);pointer-events:none;transition:opacity .2s;';
        ...            document.body.appendChild(el);
        ...        }
        ...        el.textContent = '${escaped}';
        ...    }
    EXCEPT
        Log    Could not render overlay banner on current page.    level=DEBUG
    END
    Sleep    ${pause}

Require Config Value
    [Documentation]    Fails early with a clear message when a required env.yaml value is empty.
    [Arguments]    ${value}    ${field_name}
    Should Not Be Empty    ${value}    msg=Thiếu cấu hình '${field_name}' trong config/env.yaml. Vui lòng điền trước khi chạy.

Pause For Manual Demo Step
    [Documentation]    Optionally pauses execution so a presenter can complete 2FA/CAPTCHA or inspect the screen.
    [Arguments]    ${message}    ${seconds}=5s
    Show Demo Step Banner    ${message}    pause=${seconds}

Wait For Page Content Settled
    [Documentation]    Waits for client-side navigation, network idle, and Element Plus loading overlays to fully fade out.
    [Arguments]    ${extra_pause}=1.5s
    Sleep    1s
    Wait For Load State    networkidle
    Run Keyword And Ignore Error
    ...    Wait For Function
    ...    () => Array.from(document.querySelectorAll('.el-loading-mask')).every(el => { const st = window.getComputedStyle(el); return st.display === 'none' || st.visibility === 'hidden' || parseFloat(st.opacity) < 0.05; })
    ...    timeout=20s
    Sleep    ${extra_pause}

Slow Scroll Page For Demo
    [Documentation]    Scrolls smoothly from top to bottom in steps so viewers watching the video can read all details.
    [Arguments]    ${step_px}=380    ${step_pause}=1.5s    ${max_steps}=6
    TRY
        ${scroll_height}=    Evaluate JavaScript    ${None}
        ...    () => Math.max(document.body.scrollHeight, document.documentElement.scrollHeight)
        ${viewport_height}=    Evaluate JavaScript    ${None}
        ...    () => window.innerHeight || 720
        ${max_scroll}=    Evaluate    max(0, ${scroll_height} - ${viewport_height})
        IF    ${max_scroll} <= 80
            Sleep    ${step_pause}
            RETURN
        END
        ${pos}=    Set Variable    ${0}
        FOR    ${i}    IN RANGE    ${max_steps}
            ${next_pos}=    Evaluate    min(${pos} + ${step_px}, ${max_scroll})
            Evaluate JavaScript    ${None}    window.scrollTo({ top: ${next_pos}, behavior: 'smooth' })
            Sleep    ${step_pause}
            IF    ${next_pos} >= ${max_scroll}
                BREAK
            END
            ${pos}=    Set Variable    ${next_pos}
        END
    EXCEPT
        Log    Could not slow-scroll current page.    level=DEBUG
        Sleep    ${step_pause}
    END

Capture UI Notifications
    [Documentation]    Reads any visible Element Plus toast/notification/alert/validation errors and logs them to console.
    [Arguments]    ${context}=step
    TRY
        ${messages}=    Evaluate JavaScript    ${None}
        ...    () => {
        ...        const nodes = document.querySelectorAll('.el-message, .el-notification, .el-alert, .el-form-item__error');
        ...        const texts = [];
        ...        for (const el of nodes) {
        ...            const style = window.getComputedStyle(el);
        ...            if (style.display !== 'none' && style.visibility !== 'hidden') {
        ...                const t = (el.innerText || '').trim().replace(/\\s+/g, ' ');
        ...                if (t && !texts.includes(t)) texts.push(t);
        ...            }
        ...        }
        ...        return texts;
        ...    }
        ${count}=    Get Length    ${messages}
        IF    ${count} > 0
            FOR    ${msg}    IN    @{messages}
                Log To Console    [UI-NOTICE][${context}] ${msg}
                Log    [UI-NOTICE][${context}] ${msg}    level=WARN
            END
        END
        RETURN    ${messages}
    EXCEPT
        Log    Could not inspect UI notifications.    level=DEBUG
        ${empty_list}=    Create List
        RETURN    ${empty_list}
    END
