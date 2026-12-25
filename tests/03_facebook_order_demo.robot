*** Settings ***
Documentation     Kịch bản 3: Demo đặt hàng quần áo qua Facebook (Post -> Comment -> Bot Messenger -> Chốt đơn -> Kho -> Finance).
Resource          ../resources/common.resource
Resource          ../resources/website.resource
Resource          ../resources/business.resource
Suite Setup       Open Demo Persistent Browser Session    video_subdir=03_facebook_order
Suite Teardown    Capture Failure Screenshot And Close    name=03_facebook_order_failure

*** Test Cases ***
Scenario 3 - Facebook Post Bot Chat Order Inventory And Finance
    [Tags]    demo    facebook    ecommerce    inventory    finance
    [Documentation]    Đăng bài Facebook, khách bình luận, bot phản hồi & chốt đơn gửi link thanh toán, kiểm tra đơn, xuất kho và bút toán Finance.

    # 1. Đăng nhập Business (production nếu đã cấu hình trong scenario_3_facebook_order) & mở Facebook Marketing
    Login Facebook Business
    ${before}=    Read Facebook Demo Stock
    Take Screenshot    filename=facebook_stock_before
    Should Be Equal As Numbers    ${before}    100    Tồn trước khi đặt hàng phải là 100 bộ.
    ${base}=    Resolve Business Base URL
    Go To    ${base}/finance/books/journal-books
    Wait For Elements State    css=tr.el-table__row:has-text("Facebook Demo")    visible    timeout=15s
    Open Facebook Marketing Hub

    # 2. Mở bài post Facebook và đăng bình luận thật của khách -> chờ Bot AI phản hồi
    Open Facebook Post For Comment Demo    comment_text=${scenario_3_facebook_order}[customer_comment]

    # 3. Mở Messenger cá nhân nhắn tin qua lại với Fanpage Bot để chốt đơn & thanh toán VNPay (nếu có link)
    ${order_id}=    Open Facebook Messenger And Chat With Bot    page_name=CSKH Demo

    Login Facebook Business
    Run Keyword And Continue On Failure    Verify Facebook Order    ${order_id}
    Run Keyword And Continue On Failure    Verify Facebook Stock Movement    ${order_id}    ${before}
    Verify Facebook Journal Entries    ${order_id}

*** Keywords ***
Login Facebook Business
    Login Business Staff
    ...    base_url=${scenario_3_facebook_order}[business_base]
    ...    email=${scenario_3_facebook_order}[staff_email]
    ...    password=${scenario_3_facebook_order}[staff_password]

