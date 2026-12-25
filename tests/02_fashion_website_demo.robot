*** Settings ***
Documentation     Kịch bản 2: Demo website bán hàng thời trang -> đặt hàng -> kho xuất kho -> cập nhật GHN/GHTK -> kiểm tra bút toán Finance.
Resource          ../resources/common.resource
Resource          ../resources/website.resource
Resource          ../resources/business.resource
Suite Setup       Open Demo Browser Session    video_subdir=02_fashion_website
Suite Teardown    Capture Failure Screenshot And Close    name=02_fashion_website_failure

*** Test Cases ***
Scenario 2 - Fashion Website Order Inventory Shipping And Finance
    [Tags]    demo    ecommerce    inventory    finance
    [Documentation]    Đặt hàng trên website thời trang, kiểm tra lệnh xuất kho, cập nhật GHN/GHTK và kiểm tra bút toán kế toán.

    # 1. Khách đăng nhập, đặt hàng thật (chọn GHN) và thanh toán VNPay Sandbox trên website thời trang
    Open Fashion Website
    Login Customer On Fashion Website
    Place Fashion Order On Website
    ...    product_keyword=${scenario_2_fashion_website}[product_keyword]
    ...    carrier=${scenario_2_fashion_website}[carrier]

    # 2. Đăng nhập Business, click mở đúng đơn hàng kiểm tra đã thanh toán + GHN + tổng tiền gồm phí ship
    Login Business Staff
    Open Latest Order Details    ${auth}[customer_name]
    Open Order Shipping And Update Carrier Status
    ...    carrier=${scenario_2_fashion_website}[carrier]
    ...    status=${scenario_2_fashion_website}[shipping_status]

    # 3. Vào quản lý kho kiểm tra lệnh xuất kho
    Open Inventory Stock Ledger

    # 4. Sang Finance mở chi tiết sổ nhật ký chung kiểm tra bút toán đã ghi
    Open Finance Journal Books
