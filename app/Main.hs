-- | Prints the full report.
--   Usage:  cabal run food-delivery -- data/food_orders_new_delhi.csv
module Main (main) where

import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)

import Analysis 
import Variant (myVariant, variantX, variantY)
import Data.List (elemIndex) -- search an element in a list & return its position
import Data.Maybe (isNothing)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      contents <- readFile path
      putStrLn ("Loaded " ++ show (length (lines contents)) ++ " lines from " ++ path)
      let (orders, skipped) = parseOrders contents

      putStrLn("Loaded" ++ show (length (lines contents)) ++ "lines from " ++ path)
      putStrLn("Successfully parsed orders: " ++ show(length orders))
      putStrLn("Skipped invalid rows: " ++ show skipped)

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
      putStrLn "Unrecognised discount offers:"
      case lines contents of
        [] -> putStrLn "CSV file is empty"
        headerLine:rowLines ->
          case elemIndex "Discounts and Offers" (splitField headerLine) of -- find discount column
            Nothing -> putStrLn "Discount column not found!"
            Just index -> do
              let unknownOffers =
                    [ discountText
                    | row <- rowLines 
                    , not (null row) -- checks if row empty, ignore empty row
                    , discountText <- take 1 (drop index (splitField row)) -- get discountText
                    , isNothing (parseDiscount discountText)
                    ]

              if null unknownOffers
                then putStrLn "None"
                else mapM_ print unknownOffers


      putStrLn "\n=== Q3: Profitability Analysis ==="
      putStrLn "Total platform profit or loss:"
      print (totalProfit orders)
      putStrLn "Percentage of loss-making orders:"
      print (lossPercentage orders)
      putStrLn "Top 3 restaurants by total profit:"
      mapM_ print (topProfitRestaurants 3 orders)

      putStrLn("Recommendation: ")
      putStrLn("I suggest reducing the 15% discount offer because it has the highest total discount cost of 29,939.70 rupee,")
      putStrLn("while the platform currently faces a total loss of 34,051.85 rupee.")
      putStrLn("Limiting this offer could help reduce expenses and improve overall profitability.")

      putStrLn "\n=== Q5: Personal Variant ==="
      putStrLn ("Variant Code: " ++ myVariant)
      putStrLn "X3: Top 3 customers by number of orders: "
      mapM_ print (variantX orders)
      putStrLn "Y4: Total profit with 15 rupee surcharge: "
      print (variantY orders)

      
      -- TODO: parse, then print clearly labelled answers to Q1, Q2 and Q3
    _ -> hPutStrLn stderr "Usage: food-delivery <path-to-csv>"
