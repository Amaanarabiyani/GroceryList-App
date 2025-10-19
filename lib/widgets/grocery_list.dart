import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:shopping_list/data/categories.dart';
import 'package:shopping_list/models/grocery_item.dart';
import 'package:shopping_list/widgets/new_item_screen.dart';
import 'package:http/http.dart' as http;

class GroceryList extends StatefulWidget {
  const GroceryList({super.key});

  @override
  State<GroceryList> createState() => _GroceryListState();
}

class _GroceryListState extends State<GroceryList> {
  List<GroceryItem> _groceryList = [];
  var isLoading = true;
  String? _error;

  void _addItem() async {
    final newItem = await Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => NewItemScreen(),
    ));
    if (newItem == null) {
      return;
    }
    setState(() {
      _groceryList.add(newItem);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() async {
    try {
      final url = Uri.https('app-list-57b5e-default-rtdb.firebaseio.com', 'Vegetable-List.json');

      final response = await http.get(url);
      if (response.statusCode == 200) {
        log(response.body, name: "VegeTable-List");

        if (response.statusCode != 200) {
          setState(() {
            _error = "Failed To Fetch Data";
            isLoading = false;
          });
          return;
        }

        if (response.body.isEmpty || response.body == "null") {
          setState(() {
            _groceryList = [];
            isLoading = false;
          });

          return null;
        }

        final Map<String, dynamic> listData = jsonDecode(response.body);
        final List<GroceryItem> loadedItem = [];
        for (final item in listData.entries) {
          loadedItem.add(GroceryItem(
            id: item.key,
            name: item.value['name'],
            quantity: item.value['quantity'],
            category: categories.entries.firstWhere((element) => element.value.title == item.value['category']).value,
          ));
        }

        setState(() {
          _groceryList = loadedItem;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = "Failed to load items";
        isLoading = false;
      });
      log(e.toString(), name: "Error");
    }
  }

  Future<void> _removeItem(GroceryItem item) async {
    final url = Uri.https('app-list-57b5e-default-rtdb.firebaseio.com', 'Vegetable-List/${item.id}.json');

    try {
      await http.delete(url);
      setState(() {
        _groceryList.remove(item);
      });
    } catch (e) {
      log('Error deleting item: $e', name: 'Delete Error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Your Groceries'),
        actions: [
          IconButton(
            onPressed: _addItem,
            icon: Icon(Icons.add),
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadItems();
        },
        child: Builder(
          builder: (context) {
            if (isLoading) {
              return Center(
                child: CircularProgressIndicator(),
              );
            }
            if (_groceryList.isEmpty) {
              return Center(
                child: Text("No Items Added Yet"),
              );
            }

            if (_error != null) {
              return Center(
                child: Text(_error!),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              itemCount: _groceryList.length,
              itemBuilder: (ctx, index) {
                return Dismissible(
                  key: ValueKey(_groceryList[index].id),
                  onDismissed: (direction) {
                    _removeItem(_groceryList[index]);
                  },
                  background: Container(
                    color: Colors.red,
                    child: Icon(Icons.delete, color: Colors.white),
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.only(right: 20),
                  ),
                  child: ListTile(
                    title: Text(_groceryList[index].name),
                    leading: Container(
                      width: 24,
                      height: 24,
                      color: _groceryList[index].category.color,
                    ),
                    trailing: Text(
                      _groceryList[index].quantity.toString(),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
