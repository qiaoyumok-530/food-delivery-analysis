-- | Parsing (Part B) and the answers to Q1–Q3.
--   Names and type signatures are FIXED: they are used by the automated tests.
--   Implement every function. Do not use partial functions (head, tail, !!,
--   read, fromJust) unless you justify them in a comment.
module Analysis
  ( -- * Parsing
    parseDiscount
  , collectUnknown
  , parsePayment
  , splitField
  , extractDiscountOffers
  , parseOrders
    -- * Q1 Restaurant demand
  , topRestaurants
  , ordersByPayment
    -- * Q2 The real cost of discounts
  , discountAmount
  , discountTotals
  , costliestOffer
  , averageDiscount
    -- * Q3 Profitability
  , orderProfit
  , totalProfit
  , lossPercentage
  , topProfitRestaurants
  ) where

import Order
import Toolkit (topNBy, countBy, compDescKey, groupAggregate, sumCalc, average)
import Data.Char (isDigit, toLower, isSpace)
import Data.List (elemIndex, sortOn, dropWhileEnd)
import Data.Maybe (isNothing, listToMaybe)
import Text.Read (readMaybe)

-- ---------------------------------------------------------------- Parsing
-- Removes whitespace at the start and end
trim :: String -> String
trim text = dropWhileEnd isSpace (dropWhile isSpace text)

-- must be a valid number 
parseDouble :: String -> Maybe Double 
parseDouble numberText =
  case readMaybe numberText of
    Nothing -> Nothing
    Just number
      | isNaN number || isInfinite number -> Nothing
      | otherwise -> Just number

-- reject negative numbers and numbers larger than 100
parsePercent :: String -> Maybe Double
parsePercent text =
  case parseDouble text of
    Just n
      | n >= 0 && n <= 100 -> Just n
    _ -> Nothing

-- rejects negative numbers only
parseNonNegative :: String -> Maybe Double
parseNonNegative text =
  case parseDouble text of
    Just n
      | n >= 0 -> Just n
    _ -> Nothing

-- | "" / "None" -> Just NoDiscount; "10%" / "5% on App" -> Just (Percent 5);
--   "50 off Promo" -> Just (Flat 50); anything unrecognised -> Nothing.
parseDiscount :: String -> Maybe Discount
parseDiscount discountText
  | normalised == "none" || normalised == "" = Just NoDiscount -- ND for discount text = none
  | not (any isDigit normalised) = Nothing -- no digit in the discount text = Nothing
  | otherwise =
      case break (=='%') normalised of -- break the discount text into 2 parts, first without %, second with % 
        (number, '%':_) ->
          Percent <$> parsePercent number -- percent becomes the number in the front part

        (remainingText, _) -> -- if no %
          case words remainingText of
            number:"off":_ -> -- there's an off word inside the discount text
              Flat <$> parseNonNegative number -- number becomes flat discount

            _ -> Nothing -- Nothing if no off word
  where 
    normalised = map toLower (unwords(words discountText))

collectUnknown :: (String -> Maybe a) -> [String] -> [String]
collectUnknown parser offers = [ offer | offer <- offers, 
  case parser offer of
    Nothing -> True
    Just _ -> False]


-- | "Credit Card" | "Digital Wallet" | "Cash on Delivery" (else Nothing).
parsePayment :: String -> Maybe PaymentMethod
parsePayment paymentText = 
  case normalised of
    "credit card" -> Just CreditCard
    "digital wallet" -> Just DigitalWallet
    "cash on delivery" -> Just CashOnDelivery
    _ -> Nothing
  where normalised = map toLower (unwords(words paymentText))

-- | Parse the WHOLE CSV text (including the header row).
--   Locate columns by their header NAME, not by a fixed position.
--   Returns the valid orders and the number of data rows that were skipped
--   because they were malformed (wrong number of fields, bad number,
--   unknown payment method or unrecognised discount). Blank lines are ignored.

-- I decide to have a helper function to parse each row
-- First: Split data row

splitField :: String -> [String]
splitField = go False [] []
  where
    go :: Bool -> String -> [String] -> String -> [String]
    go _ current fields [] =
      reverse (reverse current : fields)

    go inQuotes current fields (c:cs)
      | c == '"' =
          if inQuotes
            then
              case cs of
                ('"':rest) ->
                  go True ('"':current) fields rest
                _ ->
                  go False current fields cs
            else
              if null current
                then go True current fields cs
                else go False (c:current) fields cs

      | c == ',' && not inQuotes =
          go False [] (reverse current : fields) cs

      | otherwise =
          go inQuotes (c:current) fields cs


-- Second: Retrieve the specific field from a row
getRowField :: Int -> [String] -> Maybe String
getRowField positionNum row =
  case drop positionNum row of
    (field:_) -> Just (trim field)
    [] -> Nothing

-- Third: Retrive field using its header name
getFieldByName :: String -> [String] -> [String] -> Maybe String
getFieldByName dataNeed allHeaders fieldsPerRow =
  case elemIndex dataNeed allHeaders of -- find position of a column using header name
    Just positionNum -> getRowField positionNum fieldsPerRow
    Nothing -> Nothing

extractDiscountOffers :: [String] -> [String] -> [String]
extractDiscountOffers headers rows =
  [ offer
  | row <- rows
  , Just offer <- [getFieldByName "Discounts and Offers" headers (splitField row)]
  ]

parseNonEmpty :: String -> Maybe String -- ensures no empty data parse in
parseNonEmpty text
  | null cleaned = Nothing
  | otherwise = Just cleaned
  where
    cleaned = trim text

parseOrderRow :: [String] -> [String] -> Maybe Order
parseOrderRow allHeaders perRow 
  | length allHeaders /= length perRow = Nothing
  | otherwise =
    Order
      <$> (getFieldByName "Order ID" allHeaders perRow >>= parseNonEmpty)
      <*> (getFieldByName "Customer ID" allHeaders perRow >>= parseNonEmpty)
      <*> (getFieldByName "Restaurant ID" allHeaders perRow >>= parseNonEmpty)
      <*> (getFieldByName "Order Date and Time" allHeaders perRow >>= parseNonEmpty)
      <*> (getFieldByName "Delivery Date and Time" allHeaders perRow >>= parseNonEmpty)
      <*> (getFieldByName "Order Value" allHeaders perRow >>= parseNonNegative)
      <*> (getFieldByName "Delivery Fee" allHeaders perRow >>= parseNonNegative)
      <*> (getFieldByName "Payment Method" allHeaders perRow >>= parsePayment)
      <*> (getFieldByName "Discounts and Offers" allHeaders perRow >>= parseDiscount)
      <*> (getFieldByName "Commission Fee" allHeaders perRow >>= parseNonNegative)
      <*> (getFieldByName "Payment Processing Fee" allHeaders perRow >>= parseNonNegative)
      <*> (getFieldByName "Refunds/Chargebacks" allHeaders perRow >>= parseNonNegative)
    
parseOrders :: String -> ([Order], Int)
parseOrders dataset =
   case lines dataset of
    [] -> ([], 0)
    headerLine:rowLines ->
      let allHeaders = map trim (splitField headerLine)
          nonBlankRows = filter (not . null . trim) rowLines
          results = map (parseOrderRow allHeaders . splitField) nonBlankRows
          validOrders = [order | Just order <- results]
          skippedRow = length (filter isNothing results)
      in (validOrders, skippedRow)

-- ------------------------------------------------------- Q1 Restaurant demand

-- | Top n restaurants by number of orders: count descending,
--   ties broken by Restaurant ID ascending.
topRestaurants :: Int -> [Order] -> [(String, Int)]
topRestaurants n orders = topNBy (compDescKey snd) n (sortOn fst (countBy restaurantId orders))

-- | Number of orders per payment method, sorted by PaymentMethod
--   (CreditCard, DigitalWallet, CashOnDelivery). Omit methods with 0 orders.
ordersByPayment :: [Order] -> [(PaymentMethod, Int)]
ordersByPayment orders = countBy paymentMethod orders

-- ------------------------------------------------ Q2 The real cost of discounts

-- | Discount amount for an order of the given Order Value.
--   Percent p -> value * p / 100;  Flat x -> x;  NoDiscount -> 0.
discountAmount :: Double -> Discount -> Double
discountAmount value discount = 
  case discount of
    Percent p -> value * p / 100
    Flat x -> x
    NoDiscount -> 0.0 

-- | Total discount amount per offer type (excluding NoDiscount),
--   sorted by Discount.
-- discountTotals :: [Order] -> [(Discount, Double)]
-- discountTotals orders = 
--   groupAggregate fst (sumCalc snd) ordersWithDiscount
--     where
--       filteredOrders = filter ((/= NoDiscount) . discountOffer) orders
--       ordersWithDiscount = map (\order -> ( discountOffer order, discountAmount (orderValue order) (discountOffer order))) filteredOrders
-- Helper function
discountedOrderList :: [Order] -> [Order]
discountedOrderList orders = filter ((/= NoDiscount) . discountOffer) orders
-- Helper function
ordersWithDiscount :: [Order] -> [(Discount, Double)]
ordersWithDiscount orders = map (\order -> ( discountOffer order, discountAmount (orderValue order) (discountOffer order))) (discountedOrderList orders)

discountTotals :: [Order] -> [(Discount, Double)]
discountTotals orders = groupAggregate fst (sumCalc snd) (ordersWithDiscount orders)

-- | The offer type with the largest total discount (Nothing if none).
costliestOffer :: [Order] -> Maybe (Discount, Double)
costliestOffer orders = listToMaybe (topNBy (compDescKey snd) 1 (discountTotals orders))

-- | Average discount amount over ALL orders (Nothing for no orders).
averageDiscount :: [Order] -> Maybe Double
averageDiscount orders = average (\order -> discountAmount (orderValue order) (discountOffer order)) orders

-- ---------------------------------------------------------- Q3 Profitability

-- | profit = Commission Fee
--          - (Delivery Fee + Payment Processing Fee + discount amount + Refunds/Chargebacks)
orderProfit :: Order -> Double
orderProfit order = (commissionFee order) - (deliveryFee order + paymentProcessFee order + (discountAmount (orderValue order) (discountOffer order)) + refundsChargebacks order) 
  -- Profit = Commission Fee - (Delivery Fee + Payment Processing Fee + Discount Amount + Refunds/Chargebacks)

-- | Sum of orderProfit over all orders.
totalProfit :: [Order] -> Double
totalProfit orders = sumCalc orderProfit orders 

-- | Percentage (0–100) of orders with profit < 0. Nothing for no orders.
lossPercentage :: [Order] -> Maybe Double
lossPercentage orders = average (\order -> if orderProfit order < 0 then 100 else 0) orders

-- | Top n restaurants by total profit: profit descending,
--   ties broken by Restaurant ID ascending.
topProfitRestaurants :: Int -> [Order] -> [(String, Double)]
topProfitRestaurants n orders = topNBy (compDescKey snd) n (sortOn fst (groupAggregate restaurantId (sumCalc orderProfit) orders))
