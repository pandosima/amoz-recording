*** Settings ***
Documentation     Keywords for Amoz public Websites (Restaurant booking & Fashion e-commerce).
Library           Browser
Resource          common.resource

*** Variables ***
${WEBSITE_URL_OVERRIDE}    ${EMPTY}

*** Keywords ***
Resolve Restaurant Website URL
    IF    '${WEBSITE_URL_OVERRIDE}' != ''
        RETURN    ${WEBSITE_URL_OVERRIDE}
    END
    Require Config Value    ${urls}[restaurant_website]    urls.restaurant_website
    RETURN    ${urls}[restaurant_website]

Resolve Fashion Website URL
    IF    '${WEBSITE_URL_OVERRIDE}' != ''
        RETURN    ${WEBSITE_URL_OVERRIDE}
    END
    Require Config Value    ${urls}[fashion_website]    urls.fashion_website
    RETURN    ${urls}[fashion_website]

Open Restaurant Website
    ${base_url}=    Resolve Restaurant Website URL
    Go To    ${base_url}
    Wait For Load State    domcontentloaded
    Run Keyword And Ignore Error    Wait For Elements State    css=#nuxt-root header, #nuxt-root main    visible    timeout=30s
    Sleep    2s
    Show Demo Step Banner    Giới thiệu website nhà hàng Khuê Restaurant    pause=2s
    Slow Scroll Page For Demo    step_px=420    step_pause=1.5s    max_steps=4

Open Restaurant Booking Flow
    [Arguments]    ${customer_name}    ${customer_phone}    ${guests}=2    ${menu_item}=${EMPTY}
    ${base_url}=    Resolve Restaurant Website URL
    # 1. Login customer first so TableReservation form is unlocked
    IF    '${auth}[customer_login_email]' != '' and '${auth}[customer_login_password]' != ''
        Go To    ${base_url}/auth/login
        Wait For Load State    domcontentloaded
        ${has_email}=    Run Keyword And Return Status
        ...    Wait For Elements State    css=input[type="email"]    visible    timeout=25s
        IF    ${has_email}
            Show Demo Step Banner    Khách hàng đăng nhập trên website nhà hàng
            Fill Text    css=input[type="email"]    ${auth}[customer_login_email]
            Fill Text    css=input[type="password"]    ${auth}[customer_login_password]
            Click    css=button[type="submit"]
            Wait For Elements State    css=input[type="password"]    hidden    timeout=15s
            Sleep    2s
        END
    END
    # 2. Open /reservation and wait for Nuxt hydration
    Go To    ${base_url}/reservation
    Wait For Load State    domcontentloaded
    Run Keyword And Ignore Error    Wait For Elements State    css=#nuxt-root form, #nuxt-root h2    visible    timeout=30s
    Sleep    3s
    Show Demo Step Banner    Khách chọn bàn (${scenario_1_restaurant}[table_keyword], ${guests} khách) và chọn món    pause=2s
    Run Keyword And Ignore Error    Take Screenshot    filename=rest_reservation_loaded    fullPage=True
    # Select configured table button directly on the 2D floor map (e.g. B08)
    IF    '${scenario_1_restaurant}[table_keyword]' != ''
        ${tbl_loc}=    Set Variable    css=form button[type="button"]:has-text("${scenario_1_restaurant}[table_keyword]")
        ${has_tbl}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${tbl_loc} >> nth=0    visible    timeout=8s
        IF    ${has_tbl}
            Click    ${tbl_loc} >> nth=0
            Sleep    1s
            Show Demo Step Banner    Đã chọn bàn: ${scenario_1_restaurant}[table_keyword]    pause=1s
        END
    END
    # Fill guest name, phone, party size, and custom ReservationDateTimePicker
    Run Keyword And Ignore Error    Fill Text    css=form input[type="text"][required]    ${customer_name}
    Run Keyword And Ignore Error    Fill Text    css=form input[type="tel"]    ${customer_phone}
    Run Keyword And Ignore Error    Fill Text    css=form input[type="number"]    ${guests}
    ${dt_trigger}=    Set Variable    css=form button[type="button"]:has-text("dd/mm/yyyy")
    ${has_dt}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${dt_trigger} >> nth=0    visible    timeout=5s
    IF    ${has_dt}
        Click    ${dt_trigger} >> nth=0
        Sleep    0.8s
        # Click first enabled time slot (prefer 18:00, else any enabled slot)
        ${preferred_time}=    Set Variable    css=form .grid.grid-cols-2 button[type="button"]:not([disabled]):has-text("18:00")
        ${has_pref}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${preferred_time} >> nth=0    visible    timeout=3s
        IF    ${has_pref}
            Click    ${preferred_time} >> nth=0
        ELSE
            ${any_time}=    Set Variable    css=form .grid.grid-cols-2 button[type="button"]:not([disabled])
            ${has_any_time}=    Run Keyword And Return Status
            ...    Wait For Elements State    ${any_time} >> nth=0    visible    timeout=3s
            IF    ${has_any_time}
                Click    ${any_time} >> nth=0
            END
        END
        Sleep    0.8s
        # Ensure picker closes cleanly
        Run Keyword And Ignore Error    Click    ${dt_trigger} >> nth=0
        Show Demo Step Banner    Đã chọn thời gian đặt bàn    pause=1s
    END
    # Select pre-order dish right inside TableReservation form
    IF    '${menu_item}' != ''
        ${dish_plus}=    Set Variable    css=form div.flex:has(p:has-text("${menu_item}")) button:has-text("+")
        ${has_plus}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${dish_plus} >> nth=0    visible    timeout=5s
        IF    ${has_plus}
            Click    ${dish_plus} >> nth=0
            Sleep    1s
            Show Demo Step Banner    Đã chọn món ăn: ${menu_item}    pause=1.5s
        END
    END
    Slow Scroll Page For Demo    step_px=360    step_pause=1.5s    max_steps=4
    Capture UI Notifications    context=rest_reservation_before_submit
    # Submit reservation if submit button is enabled
    ${submit_btn}=    Set Variable    css=#nuxt-root form button[type="submit"]
    ${has_submit}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${submit_btn} >> nth=0    enabled    timeout=5s
    IF    ${has_submit}
        Show Demo Step Banner    Gửi yêu cầu đặt bàn & chuyển sang thanh toán cọc    pause=1s
        Click    ${submit_btn} >> nth=0
        Sleep    3s
        Capture UI Notifications    context=rest_reservation_after_submit
        Run Keyword And Ignore Error    Take Screenshot    filename=rest_after_submit    fullPage=True
    END
    # If redirected to /cart or /checkout, proceed with VNPay Sandbox payment
    ${cur_url}=    Get Url
    IF    '/cart' in '${cur_url}'
        ${buy_btn}=    Set Variable    css=.cart-block__sticky button.el-button--primary
        ${has_buy}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${buy_btn}    enabled    timeout=8s
        IF    ${has_buy}
            Click    ${buy_btn}
            Sleep    3s
        END
    END
    ${cur_url2}=    Get Url
    IF    '/checkout' in '${cur_url2}'
        ${vnpay_loc}=    Set Variable    css=label.el-radio:has(input[value="VNPAY"]), label.el-radio:has-text("VNPAY"), label.el-radio:has-text("VNPay")
        ${has_vnpay}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${vnpay_loc} >> nth=0    visible    timeout=5s
        IF    ${has_vnpay}
            Click    ${vnpay_loc} >> nth=0
            Sleep    1s
        END
        ${place_btn}=    Set Variable    css=.checkout-block__sticky button.el-button--primary
        ${can_pay}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${place_btn}    enabled    timeout=8s
        IF    ${can_pay}
            Click    ${place_btn}
            Complete VNPay Sandbox Payment
        END
    END

Open Restaurant Seat 3D View
    ${base_url}=    Resolve Restaurant Website URL
    Go To    ${base_url}/booking/seat-3d
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Khách xem sơ đồ bàn 3D (/booking/seat-3d)

Verify Reservation Lookup On Website
    [Arguments]    ${customer_name}
    ${base_url}=    Resolve Restaurant Website URL
    Go To    ${base_url}/my-reservations
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Kiểm tra reservation đã tạo (/my-reservations)    pause=2s

Open Fashion Website
    ${base_url}=    Resolve Fashion Website URL
    Go To    ${base_url}
    Wait For Load State    networkidle
    Show Demo Step Banner    Mở website bán hàng thời trang

Login Customer On Fashion Website
    [Documentation]    Logs in as a customer on the storefront /auth/login page so checkout uses a real account.
    ${base_url}=    Resolve Fashion Website URL
    Require Config Value    ${auth}[customer_login_email]       auth.customer_login_email
    Require Config Value    ${auth}[customer_login_password]    auth.customer_login_password
    Go To    ${base_url}/auth/login
    Wait For Load State    networkidle
    Show Demo Step Banner    Khách hàng đăng nhập tài khoản trên website
    Fill Text    css=input[type="email"]    ${auth}[customer_login_email]
    Fill Text    css=input[type="password"]    ${auth}[customer_login_password]
    Click    css=button[type="submit"]
    Wait For Elements State    css=input[type="password"]    hidden    timeout=15s
    Wait For Load State    networkidle
    Show Demo Step Banner    Khách hàng đã đăng nhập thành công

Place Fashion Order On Website
    [Arguments]    ${product_keyword}=${EMPTY}    ${carrier}=GHN
    ${base_url}=    Resolve Fashion Website URL
    Show Demo Step Banner    Mở danh mục "Bé gái" trên thanh menu header
    ${girls_menu}=    Set Variable    css=#nuxt-root header a:has-text("Bé gái"), #nuxt-root nav a:has-text("Bé gái"), #nuxt-root header :text("Bé gái"), #nuxt-root nav :text("Bé gái")
    ${has_girls_menu}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${girls_menu} >> nth=0    visible    timeout=8s
    IF    ${has_girls_menu}
        Click    ${girls_menu} >> nth=0
        Wait For Load State    networkidle
        Sleep    1s
    END
    # Scroll down a little so product grid is clearly visible in demo video
    Run Keyword And Ignore Error    Evaluate JavaScript    ${None}    window.scrollBy(0, 420)
    Sleep    1s
    Show Demo Step Banner    Chọn sản phẩm trong danh sách và mở trang chi tiết
    ${clicked_product}=    Set Variable    ${False}
    IF    '${product_keyword}' != ''
        ${kw_locator}=    Set Variable    css=#nuxt-root main a:has-text("${product_keyword}"), #nuxt-root a:has-text("${product_keyword}")
        ${has_kw}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${kw_locator} >> nth=0    visible    timeout=5s
        IF    ${has_kw}
            Click    ${kw_locator} >> nth=0
            Wait For Load State    networkidle
            ${clicked_product}=    Set Variable    ${True}
        END
    END
    IF    not ${clicked_product}
        ${any_product}=    Set Variable    css=#nuxt-root a[href*="/products/"]:not([href*="/products/cat/"])
        Wait For Elements State    ${any_product} >> nth=0    visible    timeout=10s
        Click    ${any_product} >> nth=0
        Wait For Load State    networkidle
    END
    Show Demo Step Banner    Đã mở trang chi tiết sản phẩm — thêm vào giỏ hàng
    Sleep    1s
    ${add_btn}=    Set Variable    css=button.pdp-btn-cart, button.pdp-btn-buy
    Wait For Elements State    ${add_btn} >> nth=0    visible    timeout=15s
    Click    ${add_btn} >> nth=0
    Wait For Load State    networkidle
    Sleep    1s
    Go To    ${base_url}/cart
    Wait For Load State    networkidle
    Show Demo Step Banner    Kiểm tra giỏ hàng và chuyển sang thanh toán
    ${has_buy_btn}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.cart-block__sticky button.el-button--primary    visible    timeout=8s
    IF    ${has_buy_btn}
        Click    css=.cart-block__sticky button.el-button--primary
        Wait For Load State    networkidle
    ELSE
        Go To    ${base_url}/checkout
        Wait For Load State    networkidle
    END
    Fill Checkout Form And Select Carrier And VNPay    carrier=${carrier}
    Capture UI Notifications    context=after_checkout_form
    ${place_order_btn}=    Set Variable    css=.checkout-block__sticky button.el-button--primary
    ${can_place_order}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${place_order_btn}    enabled    timeout=10s
    IF    ${can_place_order}
        Show Demo Step Banner    Nhấn Đặt hàng và chuyển sang cổng thanh toán VNPay
        Click    ${place_order_btn}
        Sleep    1.5s
        Capture UI Notifications    context=after_place_order
        Complete VNPay Sandbox Payment
    ELSE
        Capture UI Notifications    context=place_order_disabled
        ${current_url}=    Get Url
        Fail    Nút Place order không bật tại ${current_url} — xem log [UI-NOTICE] phía trên để biết lỗi chi tiết.
    END

Fill Checkout Form And Select Carrier And VNPay
    [Arguments]    ${carrier}=GHN
    Show Demo Step Banner    Điền đầy đủ thông tin nhận hàng, chọn ${carrier} và thanh toán VNPay
    Wait For Elements State    css=.checkout-block input >> nth=0    visible    timeout=10s
    # 1. Full name & Phone
    ${name_input}=    Set Variable    css=.checkout-block input >> nth=0
    ${phone_input}=    Set Variable    css=.checkout-block input >> nth=1
    IF    '${auth}[customer_name]' != ''
        Fill Text    ${name_input}    ${auth}[customer_name]
    END
    IF    '${auth}[customer_phone]' != ''
        Fill Text    ${phone_input}    ${auth}[customer_phone]
    END
    # 2. Province / District / Ward (works for Element Plus el-select or plain input)
    IF    '${shipping_address}[province]' != ''
        Select Checkout Region Field    index=0    value=${shipping_address}[province]
        Sleep    1s
    END
    IF    '${shipping_address}[district]' != ''
        Select Checkout Region Field    index=1    value=${shipping_address}[district]
        Sleep    1s
    END
    IF    '${shipping_address}[ward]' != ''
        Select Checkout Region Field    index=2    value=${shipping_address}[ward]
        Sleep    1s
    END
    # 3. Street address (first textarea in checkout-block)
    IF    '${shipping_address}[street]' != ''
        Fill Text    css=.checkout-block textarea >> nth=0    ${shipping_address}[street]
        Keyboard Key    press    Tab
        Sleep    1s
    END
    # 3b. Billing address (required by Checkout.vue — reuse shipping address)
    ${has_billing_textarea}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.checkout-block textarea >> nth=1    visible    timeout=3s
    IF    ${has_billing_textarea}
        IF    '${shipping_address}[province]' != ''
            Select Checkout Region Field    index=3    value=${shipping_address}[province]
        END
        IF    '${shipping_address}[district]' != ''
            Select Checkout Region Field    index=4    value=${shipping_address}[district]
        END
        IF    '${shipping_address}[ward]' != ''
            Select Checkout Region Field    index=5    value=${shipping_address}[ward]
        END
        IF    '${shipping_address}[street]' != ''
            Fill Text    css=.checkout-block textarea >> nth=1    ${shipping_address}[street]
        END
    END
    # 4. Select delivery provider radio (e.g., GHN / Giao hàng nhanh)
    ${carrier_locator}=    Set Variable    css=label.el-radio:has-text("${carrier}"), label.el-radio:has-text("Giao hàng nhanh"), label.el-radio:has-text("Giao Hang Nhanh")
    ${has_carrier}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${carrier_locator} >> nth=0    visible    timeout=5s
    IF    ${has_carrier}
        Click    ${carrier_locator} >> nth=0
        Sleep    2s
        Capture UI Notifications    context=after_carrier
        Show Demo Step Banner    Đã chọn ${carrier} — tổng tiền đã bao gồm phí vận chuyển
    END
    # 5. Select VNPAY payment method (match by radio value so it works in any language)
    ${vnpay_locator}=    Set Variable    css=label.el-radio:has(input[value="VNPAY"]), label.el-radio:has-text("VNPAY"), label.el-radio:has-text("VNPay")
    ${has_vnpay}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${vnpay_locator} >> nth=0    visible    timeout=5s
    IF    ${has_vnpay}
        Click    ${vnpay_locator} >> nth=0
        Sleep    1s
        Show Demo Step Banner    Đã chọn phương thức thanh toán VNPay
    END

Select Checkout Region Field
    [Documentation]    Selects an Element Plus el-select option or fills an input inside the shipping Province/District/Ward row.
    [Arguments]    ${index}    ${value}
    ${select_box}=    Set Variable    css=.checkout-block .el-select >> nth=${index}
    ${has_select}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${select_box}    visible    timeout=4s
    IF    ${has_select}
        Click    ${select_box}
        Sleep    0.6s
        ${filter_input}=    Set Variable    css=.checkout-block .el-select input >> nth=${index}
        Run Keyword And Ignore Error    Fill Text    ${filter_input}    ${value}
        Sleep    0.8s
        ${exact_option}=    Set Variable    css=.el-select-dropdown__item:visible:text-is("${value}")
        ${has_exact}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${exact_option} >> nth=0    visible    timeout=3s
        IF    ${has_exact}
            Click    ${exact_option} >> nth=0
        ELSE
            ${option}=    Set Variable    css=.el-select-dropdown__item:visible:has-text("${value}")
            ${has_option}=    Run Keyword And Return Status
            ...    Wait For Elements State    ${option} >> nth=0    visible    timeout=4s
            IF    ${has_option}
                Click    ${option} >> nth=0
            ELSE
                ${first_opt}=    Set Variable    css=.el-select-dropdown__item:visible >> nth=0
                ${has_first}=    Run Keyword And Return Status
                ...    Wait For Elements State    ${first_opt}    visible    timeout=3s
                IF    ${has_first}
                    Click    ${first_opt}
                ELSE
                    Keyboard Key    press    Enter
                END
            END
        END
        Sleep    0.6s
    ELSE
        Log To Console    [DEMO] Region el-select index ${index} not visible for value: ${value}
    END

Complete VNPay Sandbox Payment
    [Documentation]    Automates VNPay Sandbox payment using credentials from vnpay_sandbox in env.yaml.
    ${on_vnpay}=    Run Keyword And Return Status
    ...    Wait For Condition    Url    contains    vnpay    timeout=20s
    IF    not ${on_vnpay}
        Show Demo Step Banner    Kiểm tra kết quả đặt hàng (chưa chuyển hướng sang VNPay)
        RETURN
    END
    Show Demo Step Banner    Đang thanh toán thật qua cổng VNPay Sandbox (${vnpay_sandbox}[bank_code])
    Require Config Value    ${vnpay_sandbox}[card_number]    vnpay_sandbox.card_number
    Require Config Value    ${vnpay_sandbox}[card_holder]    vnpay_sandbox.card_holder
    Require Config Value    ${vnpay_sandbox}[expiry_date]    vnpay_sandbox.expiry_date
    Require Config Value    ${vnpay_sandbox}[otp]            vnpay_sandbox.otp
    # Step 1: On VNPay PaymentMethod page, choose domestic ATM / bank account
    ${has_domestic}=    Run Keyword And Return Status
    ...    Wait For Elements State    text=Thẻ nội địa và tài khoản ngân hàng    visible    timeout=8s
    IF    ${has_domestic}
        Click    text=Thẻ nội địa và tài khoản ngân hàng
        Wait For Load State    domcontentloaded
        Sleep    1.5s
    END
    # Step 2: Choose bank (e.g., NCB)
    ${bank_locator}=    Set Variable    css=#${vnpay_sandbox}[bank_code], button:has-text("${vnpay_sandbox}[bank_code]"), img[alt*="${vnpay_sandbox}[bank_code]" i], [data-bank-code="${vnpay_sandbox}[bank_code]"], a:has-text("${vnpay_sandbox}[bank_code]")
    ${has_bank}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${bank_locator} >> nth=0    visible    timeout=10s
    IF    ${has_bank}
        Click    ${bank_locator} >> nth=0
        Wait For Load State    domcontentloaded
        Sleep    1.5s
    END
    # Step 3: Fill card details
    Fill Text    css=#card_number_mask    ${vnpay_sandbox}[card_number]
    Fill Text    css=#cardHolder    ${vnpay_sandbox}[card_holder]
    Fill Text    css=#cardDate    ${vnpay_sandbox}[expiry_date]
    Click    css=#btnContinue >> nth=0
    Wait For Load State    domcontentloaded
    Sleep    1.5s
    # Step 4: Terms & Conditions (if shown)
    ${has_agree}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=#btnAgree, button:has-text("Đồng ý và Tiếp tục"), button:has-text("Đồng ý") >> nth=0    visible    timeout=5s
    IF    ${has_agree}
        Click    css=#btnAgree, button:has-text("Đồng ý và Tiếp tục"), button:has-text("Đồng ý") >> nth=0
        Wait For Load State    domcontentloaded
        Sleep    1.5s
    END
    # Step 5: OTP confirmation
    Fill Text    css=#otpvalue    ${vnpay_sandbox}[otp]
    Click    css=#btnConfirm >> nth=0
    Wait For Condition    Url    not contains    vnpay    timeout=30s
    Wait For Load State    domcontentloaded
    Sleep    2s
    Show Demo Step Banner    Thanh toán VNPay Sandbox thành công!
    Sleep    2s

Open Facebook Post For Comment Demo
    [Arguments]    ${comment_text}=${scenario_3_facebook_order}[customer_comment]
    IF    '${urls}[facebook_post_url]' == ''
        Log To Console    [DEMO] urls.facebook_post_url is empty; skipping external Facebook post step.
        RETURN
    END
    Go To    ${urls}[facebook_post_url]
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Mở bài đăng Facebook và đăng bình luận thật của khách
    ${comment_box}=    Set Variable    css=[role="textbox"][contenteditable="true"]
    ${has_box}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${comment_box} >> nth=0    visible    timeout=15s
    IF    ${has_box}
        Click    ${comment_box} >> nth=0
        Sleep    0.5s
        Keyboard Input    insertText    ${comment_text}
        Sleep    1s
        Show Demo Step Banner    Gửi bình luận: ${comment_text}
        Keyboard Key    press    Enter
        Sleep    2s
        # Scroll the Facebook post comment sidebar to the bottom so the new comment and Bot reply are clearly visible
        TRY
            Evaluate JavaScript    ${None}
            ...    () => {
            ...        const panes = Array.from(document.querySelectorAll('div[role="dialog"] div, div[role="complementary"] div, div')).filter(el => {
            ...            const st = window.getComputedStyle(el);
            ...            return (st.overflowY === 'auto' || st.overflowY === 'scroll') && el.scrollHeight > el.clientHeight + 40;
            ...        });
            ...        for (const el of panes) { el.scrollTop = el.scrollHeight; }
            ...        window.scrollTo({ top: document.documentElement.scrollHeight, behavior: 'smooth' });
            ...    }
        EXCEPT
            Log    Could not scroll Facebook post comments.    level=DEBUG
        END
        Show Demo Step Banner    Đang chờ Chatbot AI trả lời bình luận và nhắn tin riêng...    pause=20s
        Run Keyword And Ignore Error    Take Screenshot    filename=fb_after_comment    fullPage=False
    ELSE
        Fail    Không tìm thấy ô bình luận Facebook tại ${urls}[facebook_post_url] (kiểm tra lại phiên đăng nhập .fb-profile).
    END

Scroll Messenger Chat To Bottom
    [Documentation]    Scrolls the Facebook Messenger message pane to the latest message so the recorded video always shows new replies.
    TRY
        Evaluate JavaScript    ${None}
        ...    () => {
        ...        const candidates = Array.from(document.querySelectorAll('div[role="main"] div, div[role="grid"]')).filter(el => {
        ...            const st = window.getComputedStyle(el);
        ...            return (st.overflowY === 'auto' || st.overflowY === 'scroll') && el.scrollHeight > el.clientHeight + 20;
        ...        });
        ...        for (const el of candidates) {
        ...            el.scrollTop = el.scrollHeight;
        ...        }
        ...    }
    EXCEPT
        Log    Could not scroll Messenger container.    level=DEBUG
    END

Send Messenger Quick Reply
    [Arguments]    ${msg_box}    ${reply_text}    ${banner_text}
    Click    ${msg_box} >> nth=0
    Sleep    0.4s
    Keyboard Input    insertText    ${reply_text}
    Sleep    0.6s
    Keyboard Key    press    Enter
    Sleep    1.5s
    Scroll Messenger Chat To Bottom
    Show Demo Step Banner    ${banner_text}    pause=2s

Open Facebook Messenger And Chat With Bot
    [Documentation]    Opens personal Facebook Messenger, finds the Fanpage chat, chats with the AI bot to close the order, scrolls down continuously, and opens only the NEW VNPay link.
    [Arguments]    ${page_name}=CSKH Demo
    Go To    https://www.facebook.com/messages/
    Wait For Load State    domcontentloaded
    Sleep    4s
    Dismiss Messenger PIN Dialog
    Show Demo Step Banner    Mở Facebook Messenger để xem tin nhắn riêng từ Bot ${page_name}    pause=3s
    ${thread_locator}=    Set Variable    css=a[href*="/messages/t/"]:has-text("${page_name}")
    ${has_thread}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${thread_locator} >> nth=0    attached    timeout=12s
    IF    ${has_thread}
        ${thread_href}=    Run Keyword And Ignore Error    Get Attribute    ${thread_locator} >> nth=0    href
        IF    $thread_href[0] == 'PASS' and $thread_href[1] is not None and str($thread_href[1]) != ''
            ${target_url}=    Set Variable If    '${thread_href}[1]'.startswith('http')    ${thread_href}[1]    https://www.facebook.com${thread_href[1]}
            Go To    ${target_url}
        ELSE
            Go To    https://www.facebook.com/messages/t/1404418129430432/
        END
    ELSE
        Go To    https://www.facebook.com/messages/t/1404418129430432/
    END
    Wait For Load State    domcontentloaded
    Sleep    3s
    Dismiss Messenger PIN Dialog
    Scroll Messenger Chat To Bottom
    Show Demo Step Banner    Đã mở hội thoại với Fanpage ${page_name}    pause=2s
    Run Keyword And Ignore Error    Take Screenshot    filename=fb_messenger_initial    fullPage=False
    ${msg_box}=    Set Variable    css=[role="textbox"][contenteditable="true"]
    ${has_msg_box}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${msg_box} >> nth=0    visible    timeout=10s
    IF    ${has_msg_box}
        # Snapshot the last existing payment link HREF (not count!) because Messenger virtualizes old links out of DOM
        ${pay_link}=    Set Variable    css=a[href*="vnpay"], a[href*="l.facebook.com/l.php"][href*="vnpay"]
        ${initial_link_count}=    Get Element Count    ${pay_link}
        ${initial_last_href}=    Set Variable    ${EMPTY}
        IF    ${initial_link_count} > 0
            ${initial_last_href}=    Get Attribute    ${pay_link} >> nth=-1    href
        END
        ${initial_msg_count}=    Evaluate JavaScript    ${None}
        ...    () => document.querySelectorAll('div[role="main"] div[dir="auto"]').length
        Log To Console    [DEMO] Existing payment links: ${initial_link_count}, messages: ${initial_msg_count}
        ${order_msg}=    Set Variable    Mình muốn đặt 1 bộ Đồ bộ thun ngắn tay quần lửng Spider-Man Marvel bé trai Rabity 560.029 màu Đỏ tươi size 10Y-27-31kg, SKU 5600292501005 nhé. Giao về: ${auth}[customer_name], SĐT ${auth}[customer_phone], địa chỉ ${shipping_address}[street], ${shipping_address}[ward], ${shipping_address}[district], ${shipping_address}[province]. Giao hàng nhanh GHN và gửi mình link thanh toán VNPay nhé.
        Click    ${msg_box} >> nth=0
        Sleep    0.5s
        Keyboard Input    insertText    ${order_msg}
        Sleep    1s
        Show Demo Step Banner    Gửi thông tin đặt hàng Spider-Man Marvel & yêu cầu link VNPay    pause=1s
        Keyboard Key    press    Enter
        Sleep    1.5s
        Scroll Messenger Chat To Bottom
        # Poll up to 300s every 6s checking ONLY the latest visible bubble (immune to Messenger DOM virtualization!)
        ${found_link}=    Set Variable    ${False}
        ${replied_has_account}=    Set Variable    ${False}
        ${replied_empty_cart}=    Set Variable    ${False}
        ${replied_voucher}=    Set Variable    ${False}
        ${replied_ask_address}=    Set Variable    ${False}
        ${replied_confirm_address}=    Set Variable    ${False}
        ${replied_vat}=    Set Variable    ${False}
        ${replied_name}=    Set Variable    ${False}
        ${replied_phone}=    Set Variable    ${False}
        ${replied_final_confirm}=    Set Variable    ${False}
        ${replied_payment_provider}=    Set Variable    ${False}
        ${replied_payment_method}=    Set Variable    ${False}
        FOR    ${attempt}    IN RANGE    1    51
            ${elapsed}=    Evaluate    ${attempt} * 6
            Scroll Messenger Chat To Bottom
            ${cur_link_count}=    Get Element Count    ${pay_link}
            IF    ${cur_link_count} > 0
                ${cur_last_href}=    Get Attribute    ${pay_link} >> nth=-1    href
                IF    $cur_last_href != $initial_last_href
                    ${found_link}=    Set Variable    ${True}
                    BREAK
                END
            END
            ${latest_bot_text}=    Evaluate JavaScript    ${None}
            ...    () => { const rows = Array.from(document.querySelectorAll('div[role="main"] div[dir="auto"]')); return rows.slice(-2).map(e => (e.innerText || '').toLowerCase()).join(' '); }
            # Match the exact latest prompt from backend/ecommerce/seeding/seed_scenarios.py
            IF    not ${replied_payment_method} and ('quét mã qr' in '''${latest_bot_text}''' or 'dùng link thanh toán' in '''${latest_bot_text}''' or 'trả lời "qr" hoặc "link"' in '''${latest_bot_text}''' or 'scan a qr code' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    link    Trả lời Bot: link (dùng link thanh toán VNPay)
                ${replied_payment_method}=    Set Variable    ${True}
            ELSE IF    not ${replied_payment_provider} and ('phương thức thanh toán nào' in '''${latest_bot_text}''' or 'số thứ tự hoặc tên phương thức' in '''${latest_bot_text}''' or '2. vnpay' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    VNPAY    Trả lời Bot: chọn thanh toán VNPAY
                ${replied_payment_provider}=    Set Variable    ${True}
            ELSE IF    not ${replied_final_confirm} and ('xác nhận tiếp tục thanh toán' in '''${latest_bot_text}''' or 'shall i go ahead and proceed to payment' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    có    Trả lời Bot: có (xác nhận tiếp tục thanh toán)
                ${replied_final_confirm}=    Set Variable    ${True}
            ELSE IF    not ${replied_phone} and ('số điện thoại liên hệ' in '''${latest_bot_text}''' or 'best phone number' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    ${auth}[customer_phone]    Trả lời Bot: SĐT ${auth}[customer_phone]
                ${replied_phone}=    Set Variable    ${True}
            ELSE IF    not ${replied_name} and ('dùng tên gì cho đơn hàng' in '''${latest_bot_text}''' or 'what name should we put on the order' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    ${auth}[customer_name]    Trả lời Bot: tên ${auth}[customer_name]
                ${replied_name}=    Set Variable    ${True}
            ELSE IF    not ${replied_vat} and ('xuất hoá đơn vat' in '''${latest_bot_text}''' or 'xuất hóa đơn vat' in '''${latest_bot_text}''' or 'vat invoice' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    không    Trả lời Bot: không (không xuất hóa đơn VAT)
                ${replied_vat}=    Set Variable    ${True}
            ELSE IF    not ${replied_confirm_address} and ('địa chỉ này đã đúng chưa' in '''${latest_bot_text}''' or 'is that the correct delivery address' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    đúng    Trả lời Bot: đúng (xác nhận địa chỉ giao hàng)
                ${replied_confirm_address}=    Set Variable    ${True}
            ELSE IF    not ${replied_ask_address} and ('giao hàng đến đâu' in '''${latest_bot_text}''' or 'where should we ship' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    ${shipping_address}[street], ${shipping_address}[ward], ${shipping_address}[district], ${shipping_address}[province]    Trả lời Bot: địa chỉ giao hàng GHN
                ${replied_ask_address}=    Set Variable    ${True}
            ELSE IF    not ${replied_voucher} and ('mã giảm giá/voucher' in '''${latest_bot_text}''' or 'discount code or voucher' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    không    Trả lời Bot: không (không dùng voucher)
                ${replied_voucher}=    Set Variable    ${True}
            ELSE IF    not ${replied_has_account} and ('đã có tài khoản chưa' in '''${latest_bot_text}''' or 'do you already have one' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    có    Trả lời Bot: có (đã có tài khoản)
                ${replied_has_account}=    Set Variable    ${True}
            ELSE IF    not ${replied_empty_cart} and ('giỏ hàng của bạn đang trống' in '''${latest_bot_text}''' or 'muốn đặt gì' in '''${latest_bot_text}''')
                Send Messenger Quick Reply    ${msg_box}    Lấy cho mình 1 bộ Đồ bộ thun ngắn tay quần lửng Spider-Man Marvel bé trai Rabity 560.029 màu Đỏ tươi size 10Y-27-31kg, SKU 5600292501005 nhé    Trả lời Bot: chọn sản phẩm Spider-Man Marvel size 10Y
                ${replied_empty_cart}=    Set Variable    ${True}
            END
            Show Demo Step Banner    Đang chờ Bot AI chốt đơn và gửi link thanh toán mới (${elapsed}s / 300s)...    pause=5s
        END
        Scroll Messenger Chat To Bottom
        Run Keyword And Ignore Error    Take Screenshot    filename=fb_messenger_after_order    fullPage=False
        IF    ${found_link}
            ${href}=    Get Attribute    ${pay_link} >> nth=-1    href
            ${order_id}=    Evaluate    re.search(r'vnp_TxnRef=([a-fA-F0-9-]{36})', urllib.parse.unquote($href)).group(1)    modules=re,urllib.parse
            Log To Console    [DEMO] Order ID: ${order_id}
            Verify Facebook Variant Before Payment    ${order_id}
            Show Demo Step Banner    Click link thanh toán MỚI do Bot gửi -> mở cổng VNPay    pause=2s
            Click    ${pay_link} >> nth=-1
            Sleep    3s
            Switch Page    NEW
            Complete VNPay Sandbox Payment
            # Return to Messenger to show the post-payment confirmation message from webhook
            Close Page
            Go To    https://www.facebook.com/messages/t/1404418129430432/
            Wait For Load State    domcontentloaded
            Sleep    4s
            Dismiss Messenger PIN Dialog
            Scroll Messenger Chat To Bottom
            Show Demo Step Banner    Kiểm tra tin nhắn "Thanh toán thành công!" trên Messenger    pause=6s
            Run Keyword And Ignore Error    Take Screenshot    filename=fb_messenger_paid_confirmed    fullPage=False
            ${short_id}=    Evaluate    $order_id[:8].upper()
            Wait For Elements State    css=div[role="main"] div[dir="auto"]:has-text("#${short_id}"):has-text("Thanh toán thành công"), div[role="main"] div[dir="auto"]:has-text("#${short_id}"):has-text("payment was successful") >> nth=-1    visible    timeout=30s
        ELSE
            Fail    Chưa nhận được link thanh toán mới sau 50 lần kiểm tra.
        END
    ELSE
        Fail    Không tìm thấy ô nhập tin nhắn Messenger.
    END
    RETURN    ${order_id}

Dismiss Messenger PIN Dialog
    [Documentation]    Dismisses Facebook Messenger's 'Enter your PIN' / 'Continue without restoring?' popup when present.
    ${restore_btn}=    Set Variable    css=[role="button"]:has-text("restore messages"), button:has-text("restore messages")
    ${has_dont_restore}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${restore_btn} >> nth=0    visible    timeout=3s
    IF    ${has_dont_restore}
        Click With Options    ${restore_btn} >> nth=0    force=True
        Sleep    2s
        RETURN
    END
    ${has_pin}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=[role="dialog"]:has-text("PIN"), text=Enter your PIN    visible    timeout=3s
    IF    ${has_pin}
        ${close_btn}=    Set Variable    css=[role="dialog"] [aria-label="Close"]
        ${has_close}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${close_btn} >> nth=0    visible    timeout=2s
        IF    ${has_close}
            Click With Options    ${close_btn} >> nth=0    force=True
        ELSE
            Keyboard Key    press    Escape
        END
        Sleep    1.5s
        ${has_confirm}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${restore_btn} >> nth=0    visible    timeout=4s
        IF    ${has_confirm}
            Click With Options    ${restore_btn} >> nth=0    force=True
            Sleep    2s
        END
    END
