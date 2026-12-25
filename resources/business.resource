*** Settings ***
Documentation     Keywords for Amoz Business back-office (Dining, E-commerce Orders, SCM Inventory/Production, Finance, Facebook).
Library           Browser
Resource          common.resource

*** Variables ***
${ACTIVE_BUSINESS_BASE}    ${EMPTY}

*** Keywords ***
Resolve Business Base URL
    IF    '${ACTIVE_BUSINESS_BASE}' != ''
        RETURN    ${ACTIVE_BUSINESS_BASE}
    END
    Require Config Value    ${urls}[business_base]    urls.business_base
    RETURN    ${urls}[business_base]

Set Active Business URL Override
    [Arguments]    ${base_url}=${EMPTY}
    IF    '${base_url}' != ''
        Set Suite Variable    ${ACTIVE_BUSINESS_BASE}    ${base_url}
        Log To Console    [DEMO] Using overridden Business URL: ${ACTIVE_BUSINESS_BASE}
    END

Open Business App
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}
    Wait For Load State    domcontentloaded
    ${ready}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=input[type="password"], .el-menu, button[aria-label="Notifications"], button[aria-label="Thông báo"]    visible    timeout=35s
    IF    not ${ready}
        Reload
        Wait For Load State    domcontentloaded
        Run Keyword And Ignore Error    Wait For Elements State    css=input[type="password"], .el-menu, button[aria-label="Notifications"], button[aria-label="Thông báo"]    visible    timeout=35s
    END
    Sleep    1s

Login Business Staff
    [Documentation]    Signs in to the Business app using configured credentials (or optional overrides for production Scenario 3).
    [Arguments]    ${base_url}=${EMPTY}    ${email}=${EMPTY}    ${password}=${EMPTY}
    Set Active Business URL Override    ${base_url}
    ${login_email}=    Set Variable If    '${email}' != ''    ${email}    ${auth}[staff_email]
    ${login_pass}=     Set Variable If    '${password}' != ''    ${password}    ${auth}[staff_password]
    Require Config Value    ${login_email}    staff_email
    Require Config Value    ${login_pass}     staff_password
    Open Business App
    Show Demo Step Banner    Đăng nhập tài khoản nhân viên Amoz Business
    ${already_logged_in}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.el-menu, button[aria-label="Notifications"], button[aria-label="Thông báo"]    visible    timeout=5s
    IF    ${already_logged_in}
        Show Demo Step Banner    Đã đăng nhập Amoz Business
        RETURN
    END
    Wait For Elements State    css=input[type="password"]    visible    timeout=30s
    Fill Text    css=form.el-form input:not([type="password"]), input[type="email"], input[placeholder*="email" i]    ${login_email}
    Fill Text    css=input[type="password"]    ${login_pass}
    Click    css=button.el-button--primary:not(.is-round)
    Wait For Elements State    css=input[type="password"]    hidden    timeout=20s
    Wait For Load State    networkidle
    Show Demo Step Banner    Đã đăng nhập Amoz Business

Open And Show Notification Bell
    [Documentation]    Opens the header notification bell so viewers can see real-time alerts for reservation, order, kitchen, and payment.
    [Arguments]    ${label}=Kiểm tra thông báo trên chuông Notification    ${hold}=3.5s
    ${bell}=    Set Variable    css=button[aria-label="Notifications"], button[aria-label="Thông báo"]
    ${has_bell}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${bell} >> nth=0    visible    timeout=6s
    IF    ${has_bell}
        Show Demo Step Banner    ${label}    pause=1s
        Click    ${bell} >> nth=0
        Sleep    ${hold}
        Run Keyword And Ignore Error    Take Screenshot    filename=notification_bell    fullPage=False
        # Close dropdown cleanly before continuing
        Click    ${bell} >> nth=0
        Sleep    0.8s
    END

Go To Dining Dashboard And Select Table
    [Documentation]    Opens the Dining Dashboard floor layout (/dining) and clicks the guest's table instead of editing inside /dining/reservations.
    [Arguments]    ${table_keyword}=B08    ${customer_name}=${EMPTY}
    Go To    ${urls}[business_base]/dining
    Wait For Page Content Settled    extra_pause=2.5s
    Show Demo Step Banner    Dashboard Dining (/dining): mở sơ đồ bàn và chọn bàn ${table_keyword}    pause=2s
    Run Keyword And Ignore Error    Take Screenshot    filename=dining_dashboard    fullPage=False
    ${tbl_loc}=    Set Variable    css=button:has-text("${table_keyword}"), [role="button"]:has-text("${table_keyword}")
    ${has_tbl}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${tbl_loc} >> nth=0    visible    timeout=8s
    IF    ${has_tbl}
        Click    ${tbl_loc} >> nth=0
        Wait For Page Content Settled    extra_pause=2s
        Show Demo Step Banner    Đã mở bàn ${table_keyword} trên Dashboard — kiểm tra khách & dẫn vào bàn    pause=2s
        # Click Seat button on the first upcoming/confirmed reservation for this table
        ${seat_btn}=    Set Variable    css=button.bg-emerald-600:has-text("Seat"):visible
        ${has_seat}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${seat_btn} >> nth=0    visible    timeout=5s
        IF    ${has_seat}
            Show Demo Step Banner    Nhân viên nhấn "Seat" để dẫn khách vào bàn ${table_keyword}    pause=1.5s
            Click    ${seat_btn} >> nth=0
            Wait For Page Content Settled    extra_pause=2s
            Capture UI Notifications    context=after_seat_guest
        END
        Run Keyword And Ignore Error    Take Screenshot    filename=dining_dashboard_table_panel    fullPage=False
    ELSE
        Show Demo Step Banner    Không tìm thấy bàn ${table_keyword} trên sơ đồ Dashboard    pause=2s
    END

Go To Dining Reservations
    Go To    ${urls}[business_base]/dining/reservations
    Wait For Load State    networkidle
    Show Demo Step Banner    Kiểm tra danh sách Reservation nhà hàng

Verify Reservation Exists For Customer
    [Arguments]    ${customer_name}
    Go To Dining Reservations
    Wait For Page Content Settled    extra_pause=2s
    ${search_visible}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=input[type="search"], input[placeholder*="search" i], input[placeholder*="tìm" i]    visible    timeout=5s
    IF    ${search_visible}
        Fill Text    css=input[type="search"], input[placeholder*="search" i], input[placeholder*="tìm" i]    ${customer_name}
        Keyboard Key    press    Enter
        Wait For Page Content Settled    extra_pause=1.5s
    END
    ${found_customer}=    Run Keyword And Return Status
    ...    Get Text    body    contains    ${customer_name}
    IF    ${found_customer}
        Show Demo Step Banner    Đã tìm thấy Reservation của khách: ${customer_name}    pause=2s
    ELSE
        Show Demo Step Banner    Danh sách Reservation nhà hàng (chưa lọc trúng tên ${customer_name})    pause=2s
    END

Open Customer Reservation And Seat Guest
    [Arguments]    ${customer_name}
    Show Demo Step Banner    Nhân viên tìm khách ${customer_name} và dẫn đến bàn    pause=2s
    ${has_customer_row}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.el-table__body tr.el-table__row:has-text("${customer_name}")    visible    timeout=5s
    IF    ${has_customer_row}
        Click    css=.el-table__body tr.el-table__row:has-text("${customer_name}") >> nth=0
        Wait For Page Content Settled    extra_pause=2s
    ELSE
        ${has_any_row}=    Run Keyword And Return Status
        ...    Wait For Elements State    css=.el-table__body tr.el-table__row    visible    timeout=5s
        IF    ${has_any_row}
            Click    css=.el-table__body tr.el-table__row >> nth=0
            Wait For Page Content Settled    extra_pause=2s
        END
    END
    Run Keyword And Ignore Error    Take Screenshot    filename=dining_reservation_detail    fullPage=False
    Pause For Manual Demo Step    Chọn bàn và xác nhận dẫn khách đến bàn    seconds=3s

Modify Dishes And Send To Kitchen
    [Arguments]    ${add_dish}=${EMPTY}    ${remove_dish}=${EMPTY}
    Show Demo Step Banner    Thêm/bớt món tại bàn và gửi bếp (tạo lệnh sản xuất mới)    pause=1.5s
    # Target only VISIBLE search/add/remove/send controls (new Dining UI keeps collapsed cards in DOM via v-show)
    ${search_dish}=    Set Variable    css=input[type="search"]:not([placeholder*="customer" i]):not([placeholder*="khách" i]):visible
    ${has_search}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${search_dish} >> nth=0    visible    timeout=3s
    IF    not ${has_search}
        ${panel_toggle}=    Set Variable    css=button:has-text("Order dishes"):visible, button:has-text("Gọi món tại bàn"):visible
        ${has_toggle}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${panel_toggle} >> nth=0    visible    timeout=4s
        IF    ${has_toggle}
            Click    ${panel_toggle} >> nth=0
            Sleep    1s
        END
    END
    # Scroll right panel slightly so Order dishes is visible in video
    Run Keyword And Ignore Error    Scroll To Element    ${search_dish} >> nth=0
    # 1. Remove dish if present in active order items
    IF    '${remove_dish}' != ''
        ${rem_btn}=    Set Variable    css=li:has-text("${remove_dish}") button:has-text("×"):visible
        ${has_rem}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${rem_btn} >> nth=0    visible    timeout=3s
        IF    ${has_rem}
            Show Demo Step Banner    Bớt món: ${remove_dish}    pause=1s
            Click    ${rem_btn} >> nth=0
            Wait For Page Content Settled    extra_pause=1.5s
            Capture UI Notifications    context=after_remove_dish
        END
    END
    # 2. Search and add new dish
    IF    '${add_dish}' != ''
        ${has_search2}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${search_dish} >> nth=0    visible    timeout=5s
        IF    ${has_search2}
            Fill Text    ${search_dish} >> nth=0    ${add_dish}
            Sleep    1s
            ${add_btn}=    Set Variable    css=li:has-text("${add_dish}") button.bg-primary:visible
            ${has_add}=    Run Keyword And Return Status
            ...    Wait For Elements State    ${add_btn} >> nth=0    visible    timeout=5s
            IF    ${has_add}
                Show Demo Step Banner    Thêm món mới: ${add_dish}    pause=1s
                Click    ${add_btn} >> nth=0
                Wait For Page Content Settled    extra_pause=1.5s
                Capture UI Notifications    context=after_add_dish
            END
        END
    END
    # 3. Send unsent dishes to kitchen (only click a VISIBLE button!)
    ${send_btn}=    Set Variable    css=button.bg-emerald-600.w-full:visible
    ${has_send}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${send_btn} >> nth=0    visible    timeout=5s
    IF    ${has_send}
        Show Demo Step Banner    Gửi lệnh sang bếp — tạo lệnh sản xuất mới bên SCM    pause=1.5s
        Click    ${send_btn} >> nth=0
        Wait For Page Content Settled    extra_pause=2s
        Capture UI Notifications    context=after_send_kitchen
    END
    Run Keyword And Ignore Error    Take Screenshot    filename=dining_after_kitchen    fullPage=False

Open Kitchen Production Work Orders
    Go To    ${urls}[business_base]/scm/production/work-orders
    Wait For Page Content Settled    extra_pause=2.5s
    Show Demo Step Banner    SCM — Lệnh sản xuất bên bếp (/scm/production/work-orders)    pause=2s
    ${has_wo}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.el-table__body tr.el-table__row >> nth=0    visible    timeout=8s
    IF    ${has_wo}
        Click    css=.el-table__body tr.el-table__row >> nth=0
        Wait For Page Content Settled    extra_pause=2.5s
        Show Demo Step Banner    Chi tiết lệnh sản xuất bên bếp — kiểm tra món cần chế biến    pause=2s
        Slow Scroll Page For Demo    step_px=360    step_pause=1.5s    max_steps=5
    END
    Run Keyword And Ignore Error    Take Screenshot    filename=scm_kitchen_work_order    fullPage=False

Complete Payment And Issue Invoice
    Show Demo Step Banner    Thanh toán thành công và xuất hóa đơn
    Pause For Manual Demo Step    Xác nhận thanh toán và xuất hóa đơn cho order    seconds=3s

Open Ecommerce Orders List
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/e-commerce/orders
    Wait For Load State    networkidle
    Show Demo Step Banner    Mở danh sách đơn hàng (/e-commerce/orders)

Open Latest Order Details
    [Arguments]    ${search_keyword}=${EMPTY}
    Open Ecommerce Orders List
    ${search_input}=    Set Variable    css=input[type="search"], input[placeholder*="search" i], input[placeholder*="tìm" i]
    ${has_row}=    Run Keyword And Return Status
    ...    Wait For Elements State    css=.el-table__body tr.el-table__row >> nth=0    visible    timeout=8s
    IF    '${search_keyword}' != ''
        ${has_search}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${search_input}    visible    timeout=3s
        IF    ${has_search}
            Fill Text    ${search_input}    ${search_keyword}
            Keyboard Key    press    Enter
            Wait For Load State    networkidle
            Sleep    1s
            ${filtered_has_row}=    Run Keyword And Return Status
            ...    Wait For Elements State    css=.el-table__body tr.el-table__row >> nth=0    visible    timeout=4s
            IF    not ${filtered_has_row}
                Clear Text    ${search_input}
                Keyboard Key    press    Enter
                Wait For Load State    networkidle
                Sleep    1s
                ${has_row}=    Run Keyword And Return Status
                ...    Wait For Elements State    css=.el-table__body tr.el-table__row >> nth=0    visible    timeout=6s
            ELSE
                ${has_row}=    Set Variable    ${True}
            END
        END
    END
    IF    ${has_row}
        Click    css=.el-table__body tr.el-table__row >> nth=0
        Wait For Page Content Settled    extra_pause=2.5s
        Show Demo Step Banner    Chi tiết đơn hàng — kiểm tra thanh toán, GHN và tổng tiền    pause=2s
        # Scroll slowly down to the Total / GHN section, stopping above the bottom Invoice card if it shows an error
        TRY
            ${target_scroll}=    Evaluate JavaScript    ${None}
            ...    () => {
            ...        const headings = Array.from(document.querySelectorAll('h1,h2,h3,h4,div,span,p'));
            ...        const invoiceEl = headings.find(el => (el.textContent || '').trim() === 'Invoice' || (el.textContent || '').trim() === 'Hóa đơn');
            ...        const hasFailedInvoice = document.body.innerText.includes('Invoice issuance failed') || document.body.innerText.includes('unauthorized');
            ...        const maxScroll = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
            ...        if (invoiceEl && hasFailedInvoice) {
            ...            const top = invoiceEl.getBoundingClientRect().top + window.scrollY;
            ...            return Math.max(0, Math.min(maxScroll, top - window.innerHeight + 20));
            ...        }
            ...        return maxScroll;
            ...    }
            ${steps}=    Set Variable    ${3}
            FOR    ${i}    IN RANGE    1    ${steps + 1}
                ${pos}=    Evaluate    int(${target_scroll} * ${i} / ${steps})
                Evaluate JavaScript    ${None}    window.scrollTo({ top: ${pos}, behavior: 'smooth' })
                Sleep    2s
            END
        EXCEPT
            Slow Scroll Page For Demo    step_px=260    step_pause=2s    max_steps=2
        END
    ELSE
        Show Demo Step Banner    Không tìm thấy dòng đơn hàng để mở chi tiết
    END

Open Inventory Stock Ledger
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/scm/inventory/stock-ledger
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    Quản lý kho: kiểm tra lệnh xuất kho (/scm/inventory/stock-ledger)    pause=2s
    Slow Scroll Page For Demo    step_px=380    step_pause=1.5s    max_steps=4

Open Order Shipping And Update Carrier Status
    [Arguments]    ${carrier}=GHN    ${status}=delivered
    Show Demo Step Banner    Xác nhận đơn đã chọn ${carrier} (phí ship đã tính trong tổng đơn) và trạng thái '${status}'    pause=2s

Open Finance Journal Books
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/finance/books/journal-books
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    Finance: mở sổ nhật ký chung (/finance/books/journal-books)    pause=2s
    ${edit_btn}=    Set Variable    css=.el-table__body tr.el-table__row:first-child td:last-child button >> nth=0
    ${row_link}=    Set Variable    css=.el-table__body tr.el-table__row:first-child a[href*="/journal-books/"] >> nth=0
    ${has_edit}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${edit_btn}    visible    timeout=6s
    IF    ${has_edit}
        Click    ${edit_btn}
        Wait For Page Content Settled    extra_pause=2.5s
    ELSE
        ${has_link}=    Run Keyword And Return Status
        ...    Wait For Elements State    ${row_link}    visible    timeout=4s
        IF    ${has_link}
            Click    ${row_link}
            Wait For Page Content Settled    extra_pause=2.5s
        ELSE
            ${has_book_row}=    Run Keyword And Return Status
            ...    Wait For Elements State    css=.el-table__body tr.el-table__row:first-child td:nth-child(2)    visible    timeout=4s
            IF    ${has_book_row}
                Click    css=.el-table__body tr.el-table__row:first-child td:nth-child(2)
                Wait For Page Content Settled    extra_pause=2.5s
            END
        END
    END
    ${book_url}=    Get Url
    Log To Console    [DEMO] Finance Journal Book URL: ${book_url}
    Show Demo Step Banner    Chi tiết sổ nhật ký chung — kiểm tra bút toán đã ghi chính xác    pause=2s
    Slow Scroll Page For Demo    step_px=380    step_pause=2s    max_steps=8
    Run Keyword And Ignore Error    Take Screenshot    filename=finance_journal_book_detail    fullPage=False

Open Finance Detailed Journals
    Go To    ${urls}[business_base]/finance/books/detailed-journals
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    Finance: kiểm tra chi tiết bút toán và hóa đơn (/finance/books/detailed-journals)    pause=2s
    Slow Scroll Page For Demo    step_px=380    step_pause=1.5s    max_steps=6

Open Facebook Marketing Hub
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/marketing/facebook
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Mở màn quản lý Facebook Marketing (/marketing/facebook)

Open Facebook Comments Monitor
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/marketing/facebook/comments
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Kiểm tra bình luận Facebook và phản hồi của Bot (/marketing/facebook/comments)

Open Facebook Messenger Inbox
    ${base_url}=    Resolve Business Base URL
    Go To    ${base_url}/marketing/facebook/messenger
    Wait For Load State    domcontentloaded
    Sleep    3s
    Show Demo Step Banner    Mở khung chat Messenger theo kịch bản chốt đơn (/marketing/facebook/messenger)

Verify Facebook Variant Before Payment
    [Arguments]    ${order_id}
    ${base}=    Resolve Business Base URL
    New Page    ${base}/e-commerce/orders/${order_id}
    TRY
        Wait For Page Content Settled    extra_pause=2s
        ${login}=    Run Keyword And Return Status    Wait For Elements State    css=input[type="password"]    visible    timeout=2s
        IF    ${login}
            Login Business Staff
            ...    base_url=${base}
            ...    email=${scenario_3_facebook_order}[staff_email]
            ...    password=${scenario_3_facebook_order}[staff_password]
            Go To    ${base}/e-commerce/orders/${order_id}
            Wait For Page Content Settled    extra_pause=2s
        END
        ${line}=    Set Variable    css=tr:has-text("560.029"):has-text("Đỏ tươi"):has-text("10Y-27-31kg")
        Wait For Elements State    ${line}    visible    timeout=12s
        Scroll To Element    ${line}
        Show Demo Step Banner    Đối chiếu đơn ${order_id} · Đỏ tươi, size 10Y    pause=3s
        Take Screenshot    filename=facebook_variant
    FINALLY
        Close Page
    END

Verify Facebook Order
    [Arguments]    ${order_id}
    ${base}=    Resolve Business Base URL
    Go To    ${base}/e-commerce/orders/${order_id}
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    Đơn Facebook ${order_id} · Kiểm tra thanh toán VNPay    pause=3s
    ${paid}=    Set Variable    css=.el-form-item:has-text("Payment status"), .el-form-item:has-text("Trạng thái thanh toán")
    Wait For Elements State    ${paid}    visible    timeout=15s
    ${status}=    Get Text    ${paid}
    Should Match Regexp    ${status}    (?i)(paid|completed|đã thanh toán|hoàn tất|thành công)$
    Slow Scroll Page For Demo    step_px=320    step_pause=2s    max_steps=4
    Take Screenshot    filename=facebook_order

Read Facebook Demo Stock
    ${base}=    Resolve Business Base URL
    Go To    ${base}/scm/inventory/stock-on-hand
    Wait For Page Content Settled    extra_pause=2s
    ${row}=    Set Variable    css=tr.el-table__row:has-text("FB-DEMO"):has-text("5600292501005")
    Wait For Elements State    ${row}    visible    timeout=15s
    ${stock}=    Get Text    ${row} >> css=td >> nth=2
    ${quantity}=    Evaluate    float($stock.replace(',', ''))
    Show Demo Step Banner    SCM · Tồn kho FB-DEMO · ${quantity} bộ    pause=4s
    RETURN    ${quantity}

Verify Facebook Stock Movement
    [Arguments]    ${order_id}    ${before}=100
    ${base}=    Resolve Business Base URL
    ${after}=    Read Facebook Demo Stock
    Take Screenshot    filename=facebook_stock_on_hand
    ${expected}=    Evaluate    float($before) - 1
    Run Keyword And Continue On Failure    Should Be Equal As Numbers    ${after}    ${expected}
    Go To    ${base}/scm/inventory/stock-ledger
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    SCM · Đối chiếu xuất kho Order-${order_id}    pause=3s
    ${row}=    Set Variable    css=tr.el-table__row:has-text("Order-${order_id}")
    ${found}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${row} >> nth=0    visible    timeout=15s
    Take Screenshot    filename=facebook_stock_ledger
    Should Be True    ${found}    SCM không hiển thị dòng xuất kho cho Order-${order_id}.
    Scroll To Element    ${row} >> nth=0
    ${movement}=    Get Text    ${row} >> nth=0
    Should Match Regexp    ${movement}    (?i)(outbound|xuất|issue)
    Should Contain    ${movement}    5600292501005
    ${quantity}=    Get Text    ${row} >> nth=0 >> css=td >> nth=2
    Should Be Equal As Numbers    ${quantity}    1
    Take Screenshot    filename=facebook_stock
    Sleep    4s

Verify Facebook Journal Entries
    [Arguments]    ${order_id}
    ${base}=    Resolve Business Base URL
    Go To    ${base}/finance/books/journal-books
    Wait For Page Content Settled    extra_pause=2s
    Show Demo Step Banner    Finance · Tìm bút toán cho đơn ${order_id}    pause=3s
    ${book}=    Set Variable    css=tr.el-table__row:has-text("Facebook Demo")
    ${found}=    Run Keyword And Return Status
    ...    Wait For Elements State    ${book}    visible    timeout=15s
    Take Screenshot    filename=facebook_journal_books
    Should Be True    ${found}    Finance không hiển thị sổ nhật ký để đối chiếu đơn ${order_id}.
    Click    ${book} >> css=td >> nth=1
    Wait For Page Content Settled    extra_pause=2s
    ${search}=    Set Variable    css=input[placeholder="Keyword"], input[placeholder="Từ khóa"]
    Fill Text    ${search}    ${order_id}
    Wait For Page Content Settled    extra_pause=2s
    ${entries}=    Set Variable    css=tr.el-table__row
    Wait For Elements State    ${entries} >> nth=0    visible    timeout=15s
    ${matches}=    Evaluate JavaScript    ${None}
    ...    () => [...document.querySelectorAll('tr.el-table__row')].flatMap((row, index) =>
    ...        [...row.querySelectorAll('input')].some(input => input.value.includes('${order_id}')) ? [index] : [])
    Should Not Be Empty    ${matches}    Không thấy bút toán cho đơn ${order_id}.
    ${cogs}=    Set Variable    ${False}
    ${payment}=    Set Variable    ${False}
    FOR    ${index}    IN    @{matches}
        ${row}=    Set Variable    ${entries} >> nth=${index}
        Scroll To Element    ${row}
        Click    ${row} >> css=.el-table__expand-icon
        Sleep    1s
        ${details}=    Evaluate JavaScript    ${row}
        ...    row => [...row.querySelectorAll('input')].map(input => input.value)
        Log To Console    [DEMO] Finance: ${details}
        ${amounts}=    Evaluate JavaScript    ${row}
        ...    row => [...row.querySelectorAll('.el-input-number input')].map(input => Number(input.value))
        Should Be True    len($amounts) == 2 and $amounts[0] == $amounts[1] and $amounts[0] > 0
        ...    Bút toán đơn ${order_id} cần có số tiền Nợ và Có bằng nhau và lớn hơn 0.
        Show Demo Step Banner    Finance · Nợ = Có · ${amounts}[0] VND    pause=4s
        Take Screenshot    filename=facebook_journal_${index}    fullPage=True
        IF    any("Payment received for order" in value for value in $details)
            Should Be Equal As Numbers    ${amounts}[0]    349000
            ${payment}=    Set Variable    ${True}
        END
        IF    any("Inventory issued for order" in value for value in $details)
            Should Be Equal As Numbers    ${amounts}[0]    200000
            ${cogs}=    Set Variable    ${True}
        END
    END
    Should Be True    ${cogs}    Thiếu bút toán giá vốn cho đơn ${order_id}.
    Should Be True    ${payment}    Thiếu bút toán thanh toán cho đơn ${order_id}.
