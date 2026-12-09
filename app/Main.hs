-- | Prints the full report.
--   Usage:  cabal run food-delivery -- data/food_orders_new_delhi.csv
module Main (main) where

import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)

import Analysis
    ( parseDiscount,
      parseOrders,
      splitField,
      collectUnknown,
      extractDiscountOffers,
      topRestaurants,
      ordersByPayment,
      discountTotals,
      costliestOffer,
      averageDiscount,
      totalProfit,
      lossPercentage,
      topProfitRestaurants ) 
import Variant (myVariant, variantX, variantY)
import Text.Printf (printf)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      contents <- readFile path
      putStrLn ("Loaded " ++ show (length (lines contents)) ++ " lines from " ++ path)
      let (orders, skipped) = parseOrders contents
          unknownOffers :: [String]
          unknownOffers =
            case lines contents of
              [] -> []
              (headerLine:rowLines) ->
                let headers = splitField headerLine
                    extracted = extractDiscountOffers headers rowLines
                in collectUnknown parseDiscount extracted


      putStrLn("Successfully parsed orders: " ++ show(length orders))
      putStrLn("Skipped invalid rows: " ++ show skipped)
      putStrLn "Unrecognised Discount Text:"
      if null unknownOffers
        then putStrLn "None"
        else mapM_ (putStrLn . ("- " ++)) unknownOffers

      putStrLn "\n=== Q1: Restaurant Demand and Orders by Payment Method ==="
      putStrLn "Top 3 restaurants by order count: "
      mapM_ print (topRestaurants 3 orders)

      putStrLn "Orders by payment method: "
      mapM_ print (ordersByPayment orders)

      putStrLn "\n=== Q2: Discount Analysis ==="
      putStrLn "Total discount by offer type:"
      mapM_ print (discountTotals orders)
      putStrLn "Costliest discount offer:"
      print (costliestOffer orders)
      putStrLn "Average discount per order:"
      print (averageDiscount orders)

      putStrLn "\n=== Q3: Profitability Analysis ==="
      putStrLn "Total platform profit or loss:"
      print (totalProfit orders)
      putStrLn "Percentage of loss-making orders:"
      print (lossPercentage orders)
      putStrLn "Top 3 restaurants by total profit:"
      mapM_ print (topProfitRestaurants 3 orders)

      putStrLn "\nRecommendation:"
      case costliestOffer orders of
        Just (discount, amount) -> do
          putStr "I suggest reviewing the "
          putStr (show discount)
          printf " discount offer because it has the highest total discount cost of %.2f.\n" amount
        Nothing ->
          putStrLn "There are no discount offers available for comparison."
      let currentProfit = totalProfit orders
      case compare currentProfit 0 of
        GT ->
          printf "The platform currently generates a total profit of %.2f.\n" currentProfit
        LT ->
          printf "The platform currently faces a total loss of %.2f.\n" (abs currentProfit)
        EQ ->
          putStrLn "The platform currently breaks even."
      putStrLn "Reviewing promotional expenses could help maintain financial sustainability while keeping discounts attractive to customers."

      putStrLn "\n=== Q5: Personal Variant ==="
      putStrLn ("Variant Code: " ++ myVariant)
      putStrLn "X3: Top 3 customers by number of orders: "
      mapM_ print (variantX orders)
      putStrLn "Y4: Total profit with 15 rupee surcharge: "
      print (variantY orders)

    _ -> hPutStrLn stderr "Usage: food-delivery <path-to-csv>"
