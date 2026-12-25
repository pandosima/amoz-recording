*** Settings ***
Documentation     Kịch bản 1: Demo website nhà hàng -> đặt bàn & cọc -> nhân viên dẫn khách & gọi bếp -> thanh toán/hóa đơn -> Finance.
Resource          ../resources/common.resource
Resource          ../resources/website.resource
Resource          ../resources/business.resource
Suite Setup       Open Demo Browser Session    video_subdir=01_restaurant
Suite Teardown    Capture Failure Screenshot And Close    name=01_restaurant_failure

*** Test Cases ***
Scenario 1 - Restaurant Reservation Kitchen Invoice And Finance
    [Tags]    demo    restaurant    finance
    [Documentation]    Khách đặt chỗ & cọc trên website, nhân viên phục vụ & gọi bếp, xuất hóa đơn và kiểm tra bút toán Finance.

    # 1. Giới thiệu website nhà hàng & khách đặt chỗ + thanh toán cọc
    Open Restaurant Website
    Open Restaurant Booking Flow
    ...    customer_name=${auth}[customer_name]
    ...    customer_phone=${auth}[customer_phone]
    ...    guests=${scenario_1_restaurant}[reservation_guests]
    ...    menu_item=${scenario_1_restaurant}[menu_item_keyword]

    # 2. Kiểm tra reservation trên website & đăng nhập Business xem chuông thông báo
    Verify Reservation Lookup On Website    ${auth}[customer_name]
    Login Business Staff
    Open And Show Notification Bell    label=Thông báo đặt bàn & thanh toán cọc mới trên chuông Notification    hold=4s

    # 3. Nhân viên thao tác trên Dining DASHBOARD (/dining): click bàn B08, dẫn khách vào bàn, thêm/bớt món & gọi bếp
    Go To Dining Dashboard And Select Table
    ...    table_keyword=${scenario_1_restaurant}[table_keyword]
    ...    customer_name=${auth}[customer_name]
    Modify Dishes And Send To Kitchen
    ...    add_dish=${scenario_1_restaurant}[add_dish_keyword]
    ...    remove_dish=${scenario_1_restaurant}[remove_dish_keyword]

    # 4. Sang SCM -> Lệnh sản xuất của bếp & xem chuông thông báo bếp
    Open Kitchen Production Work Orders
    Open And Show Notification Bell    label=Thông báo bếp & cập nhật trạng thái chế biến    hold=3.5s

    # 5. Thanh toán thành công, xuất hóa đơn, kiểm tra Order & chuông thông báo hoàn tất
    Complete Payment And Issue Invoice
    Open Latest Order Details    ${auth}[customer_name]
    Open And Show Notification Bell    label=Thông báo đơn hàng & hoàn thành    hold=3.5s

    # 6. Sang Finance mở chi tiết sổ nhật ký chung kiểm tra bút toán đã ghi
    Open Finance Journal Books
