with open("customer/lib/pages/quick_booking_page.dart", "r", encoding="utf-8") as f:
    text = f.read()

text = text.replace("queryParameters: queryParams,", "queryParams: queryParams,")
text = text.replace("activeColor: _kGreenActive,", "activeTrackColor: _kGreenActive,")
text = text.replace("${_displayDate}", "$_displayDate")
text = text.replace("${_formattedDateParam}", "$_formattedDateParam")

with open("customer/lib/pages/quick_booking_page.dart", "w", encoding="utf-8") as f:
    f.write(text)

print("quick_booking_page.dart updated successfully!")

